CC          ?= gcc
PKG_CONFIG  ?= pkg-config
CFLAGS      ?= -O3 -Wall -Wextra
CPPFLAGS    ?=
LDFLAGS     ?=
LDLIBS      ?=

# Detect Windows vs. Unix-like environments
ifeq ($(OS),Windows_NT)
	EXE            := .exe
	MKDIR           = mkdir
	RM_RF           = rmdir /S /Q
	LIBUSB_PATH    ?= .
	LIBUSB_NAME    ?= usb-1.0
	LIBUSB_INCLUDE ?= -I$(LIBUSB_PATH)/include
	LIBUSB_LIBRARY ?= -L$(LIBUSB_PATH)/lib -l$(LIBUSB_NAME) -static
	WSOCK          ?= -lws2_32
	PORTAL_CFLAGS  :=
	PORTAL_LIBS    :=
else
	EXE            :=
	MKDIR           = mkdir -p
	RM_RF           = rm -rf
	UNAME_S        := $(shell uname -s)
	LIBUSB_NAME    ?= usb-1.0
	LIBUSB_INCLUDE ?=
	LIBUSB_LIBRARY ?= -l$(LIBUSB_NAME)
	WSOCK          :=
	PORTAL_CFLAGS  := $(shell $(PKG_CONFIG) --cflags libelogind 2>/dev/null)
	PORTAL_LIBS    := $(shell $(PKG_CONFIG) --libs libelogind 2>/dev/null)
endif

SRC_DIR := src
OBJ_DIR := build/obj
BIN_DIR := bin

TARGETS := \
	$(BIN_DIR)/portal_launch$(EXE) \
	$(BIN_DIR)/remote_fb_sender$(EXE) \
	$(BIN_DIR)/rgb8topixel$(EXE) \
	$(BIN_DIR)/format$(EXE) \
	$(BIN_DIR)/bundle$(EXE) \
	$(BIN_DIR)/waveform$(EXE) \
	$(BIN_DIR)/rqstdata$(EXE) \
	$(BIN_DIR)/siosend$(EXE) \
	$(BIN_DIR)/memtest$(EXE) \
	$(BIN_DIR)/usbtest$(EXE)

USB_TARGETS := \
	$(BIN_DIR)/remote_fb_sender$(EXE) \
	$(BIN_DIR)/siosend$(EXE) \
	$(BIN_DIR)/memtest$(EXE) \
	$(BIN_DIR)/usbtest$(EXE) \
	$(BIN_DIR)/rqstdata$(EXE) \
	$(BIN_DIR)/waveform$(EXE)

.PHONY: all clean distclean

all: $(TARGETS)

# Shared object rules (enables incremental builds & parallel make -j)
$(OBJ_DIR)/%.o: $(SRC_DIR)/%.c
	@$(MKDIR) $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) -MMD -MP -c $< -o $@

# Per-target flags
$(OBJ_DIR)/portal_launch.o: CFLAGS += -O2 $(PORTAL_CFLAGS)
$(USB_TARGETS): CPPFLAGS += $(LIBUSB_INCLUDE)

# Executables
$(BIN_DIR)/portal_launch$(EXE): $(OBJ_DIR)/portal_launch.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(PORTAL_LIBS) $(LDLIBS)

$(BIN_DIR)/rgb8topixel$(EXE): $(OBJ_DIR)/rgb8topixel.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LDLIBS)

$(BIN_DIR)/format$(EXE): $(OBJ_DIR)/format.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LDLIBS)

$(BIN_DIR)/bundle$(EXE): $(OBJ_DIR)/bundle.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LDLIBS)

$(BIN_DIR)/rqstdata$(EXE): $(OBJ_DIR)/rqstdata.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LDLIBS)

$(BIN_DIR)/waveform$(EXE): $(OBJ_DIR)/waveform.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LDLIBS)

$(BIN_DIR)/usbtest$(EXE): $(OBJ_DIR)/usbtest.o $(OBJ_DIR)/lfsr.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LIBUSB_LIBRARY) $(LDLIBS)

$(BIN_DIR)/remote_fb_sender$(EXE): $(OBJ_DIR)/remote_fb_sender.o $(OBJ_DIR)/siolib.o $(OBJ_DIR)/hdlc.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LIBUSB_LIBRARY) $(WSOCK) $(LDLIBS)

$(BIN_DIR)/siosend$(EXE): $(OBJ_DIR)/siosend.o $(OBJ_DIR)/siolib.o $(OBJ_DIR)/hdlc.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LIBUSB_LIBRARY) $(WSOCK) $(LDLIBS)

$(BIN_DIR)/memtest$(EXE): $(OBJ_DIR)/memtest.o $(OBJ_DIR)/lfsr.o $(OBJ_DIR)/siolib.o $(OBJ_DIR)/hdlc.o
	@$(MKDIR) $(@D)
	$(CC) $(LDFLAGS) $^ -o $@ $(LIBUSB_LIBRARY) $(WSOCK) $(LDLIBS)

# Header dependency tracking
DEPS := $(wildcard $(OBJ_DIR)/*.d)
-include $(DEPS)

clean:
	-$(RM_RF) $(BIN_DIR)

distclean: clean
	-$(RM_RF) build
