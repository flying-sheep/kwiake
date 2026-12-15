build_type := "Debug"

# Configure (if needed) and build
# e.g.: `just build_type=Release build`
build:
    cmake -B build -G Ninja -DCMAKE_BUILD_TYPE={{build_type}}
    cmake --build build

# Build and run; QML errors go to stderr instead of the journal
run *args: build
    QT_FORCE_STDERR_LOGGING=1 build/bin/kwiake {{args}}

# Install to the system (or a prefix: `just install ~/.local`)
install prefix="/usr/local": (build)
    cmake --install build --prefix {{prefix}}

# Crop a full-width screenshot to screenshot.png (cuts out the middle)
screenshot src:
    ./screenshot.py {{src}} screenshot.png

clean:
    rm -rf build
