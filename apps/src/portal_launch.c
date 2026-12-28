#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include <systemd/sd-bus.h>

#define DEFAULT_REMOTE_HOST "kit"

static sd_bus *bus = NULL;
static char session_path[256] = {0};
static int step = 0;
static int pw_fd = -1;
static uint32_t node_id = 0;
static const char *target_host = DEFAULT_REMOTE_HOST;

static int on_response(sd_bus_message *m, void *userdata, sd_bus_error *ret_error)
{
    (void)userdata;
    (void)ret_error;

    uint32_t response = 1;
    if (sd_bus_message_read(m, "u", &response) < 0 || response != 0) {
        fprintf(stderr, "Portal request failed or cancelled (step %d, code %u)\n", step, response);
        exit(1);
    }

    if (step == 0) {
        sd_bus_message_enter_container(m, 'a', "{sv}");
        const char *key;
        while (sd_bus_message_enter_container(m, 'e', "sv") > 0) {
            sd_bus_message_read(m, "s", &key);
            if (strcmp(key, "session_handle") == 0) {
                const char *val;
                sd_bus_message_enter_container(m, 'v', "s");
                sd_bus_message_read(m, "s", &val);
                snprintf(session_path, sizeof(session_path), "%s", val);
                sd_bus_message_exit_container(m);
            } else {
                sd_bus_message_skip(m, "v");
            }
            sd_bus_message_exit_container(m);
        }
        sd_bus_message_exit_container(m);

        step = 1;
        // types = 1 (MONITOR), cursor_mode = 2 (EMBEDDED in frame)
        sd_bus_call_method(bus, "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                           "org.freedesktop.portal.ScreenCast", "SelectSources",
                           NULL, NULL, "oa{sv}", session_path, 2,
                           "types", "u", 1,
                           "cursor_mode", "u", 2);
    } else if (step == 1) {
        step = 2;
        sd_bus_call_method(bus, "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                           "org.freedesktop.portal.ScreenCast", "Start",
                           NULL, NULL, "osa{sv}", session_path, "", 0);
    } else if (step == 2) {
        sd_bus_message_enter_container(m, 'a', "{sv}");
        const char *key;
        while (sd_bus_message_enter_container(m, 'e', "sv") > 0) {
            sd_bus_message_read(m, "s", &key);
            if (strcmp(key, "streams") == 0) {
                sd_bus_message_enter_container(m, 'v', "a(ua{sv})");
                sd_bus_message_enter_container(m, 'a', "(ua{sv})");
                if (sd_bus_message_enter_container(m, 'r', "ua{sv}") > 0) {
                    sd_bus_message_read(m, "u", &node_id);
                    sd_bus_message_skip(m, "a{sv}");
                    sd_bus_message_exit_container(m);
                }
                sd_bus_message_exit_container(m);
                sd_bus_message_exit_container(m);
            } else {
                sd_bus_message_skip(m, "v");
            }
            sd_bus_message_exit_container(m);
        }
        sd_bus_message_exit_container(m);

        sd_bus_message *reply = NULL;
        if (sd_bus_call_method(bus, "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                               "org.freedesktop.portal.ScreenCast", "OpenPipeWireRemote",
                               NULL, &reply, "oa{sv}", session_path, 0) < 0) {
            fprintf(stderr, "OpenPipeWireRemote failed\n");
            exit(1);
        }
        int fd = -1;
        sd_bus_message_read(reply, "h", &fd);
        pw_fd = fcntl(fd, F_DUPFD_CLOEXEC, 3);
        fcntl(pw_fd, F_SETFD, 0);
        sd_bus_message_unref(reply);

        char cmd[512];
        snprintf(cmd, sizeof(cmd),
                 "gst-launch-1.0 -q pipewiresrc fd=%d path=%u always-copy=true keepalive-time=100 ! "
                 "video/x-raw ! videoconvert ! videoscale ! "
                 "video/x-raw,format=BGRx,width=1600,height=900 ! "
                 "queue max-size-buffers=1 leaky=downstream ! "
                 "fdsink fd=1 sync=false | ./bin/remote_fb_sender \"%s\"",
                 pw_fd, node_id, target_host);

        pid_t pid = fork();
        if (pid < 0) {
            perror("fork");
            exit(1);
        }
        if (pid == 0) {
            execl("/bin/sh", "sh", "-c", cmd, NULL);
            perror("execl");
            _exit(1);
        }

        close(pw_fd);
        int status = 0;
        waitpid(pid, &status, 0);
        exit(WIFEXITED(status) ? WEXITSTATUS(status) : 1);
    }
    return 0;
}

int main(int argc, char *argv[])
{
    if (argc > 1 && argv[1][0] != '\0') {
        target_host = argv[1];
    }

    if (sd_bus_open_user(&bus) < 0) {
        fprintf(stderr, "Failed to connect to session D-Bus\n");
        return 1;
    }

    sd_bus_add_match(bus, NULL,
                     "type='signal',sender='org.freedesktop.portal.Desktop',"
                     "interface='org.freedesktop.portal.Request',member='Response'",
                     on_response, NULL);

    if (sd_bus_call_method(bus, "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                           "org.freedesktop.portal.ScreenCast", "CreateSession",
                           NULL, NULL, "a{sv}", 1, "session_handle_token", "s", "vkms_sess") < 0) {
        fprintf(stderr, "CreateSession failed\n");
        return 1;
    }

    for (;;) {
        sd_bus_process(bus, NULL);
        sd_bus_wait(bus, (uint64_t)-1);
    }
}
