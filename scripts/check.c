// What check.py does, for a phone: check <library> <version> <function...>
#include <dlfcn.h>
#include <stdio.h>
#include <string.h>

#define FUNCTION(result, name, ...) \
    result (*name)(__VA_ARGS__) = (result (*)(__VA_ARGS__))dlsym(library, "Cronet_" #name)

int main(int argc, char **argv) {
    if (argc < 4) return 2;
    void *library = dlopen(argv[1], RTLD_NOW | RTLD_LOCAL);
    if (!library) {
        printf("%s\n", dlerror());
        return 1;
    }
    int missing = 0;
    for (int i = 3; i < argc; i++) {
        if (!dlsym(library, argv[i])) {
            printf("not in the library: %s\n", argv[i]);
            missing = 1;
        }
    }
    if (missing) return 1;

    FUNCTION(void *, Engine_Create, void);
    FUNCTION(const char *, Engine_GetVersionString, void *);
    FUNCTION(void *, EngineParams_Create, void);
    FUNCTION(int, Engine_StartWithParams, void *, void *);
    FUNCTION(int, Engine_Shutdown, void *);
    FUNCTION(void, EngineParams_Destroy, void *);
    FUNCTION(void, Engine_Destroy, void *);
    void *engine = Engine_Create();
    const char *version = Engine_GetVersionString(engine);
    printf("%d functions, %s\n", argc - 3, version);
    size_t pinned = strlen(argv[2]);
    if (strncmp(version, argv[2], pinned) || (version[pinned] && version[pinned] != '@')) return 1;
    void *params = EngineParams_Create();
    int started = Engine_StartWithParams(engine, params);
    int stopped = Engine_Shutdown(engine);
    EngineParams_Destroy(params);
    Engine_Destroy(engine);
    printf("start %d, shutdown %d\n", started, stopped);
    return started || stopped;
}
