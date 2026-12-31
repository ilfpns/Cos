#ifndef BLURCONFIG
#define BLURCONFIG

struct BlurConfig {
    int width = 0;
    int height = 0;
    int radius = 5;
    int streamCount = 3;
    int queueLimit = 2;
};

#endif
