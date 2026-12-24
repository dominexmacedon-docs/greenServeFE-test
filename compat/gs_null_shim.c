#include <stddef.h>

/*
 * Compatibility symbol for the server 1.0.8 shared object.
 * server.c references gs_null() only in its invalid-API fallback path.
 * The application uses the native_api->null callback during normal startup.
 * Keep this GSValue layout synchronized with greenServeFE value.h (ABI v1).
 */
typedef enum {
    V_NULL, V_NUMBER, V_BOOL, V_STRING, V_ARRAY,
    V_OBJECT, V_FUNCTION, V_NATIVE, V_ITER
} GSValueType;

typedef union {
    double number;
    int boolean;
    struct { char *data; size_t *refs; } string;
    void *array;
    void *object;
    struct { void *code; void *closure; } function;
    void (*native)(void);
    void *iter;
} GSValuePayload;

typedef struct {
    GSValueType type;
    GSValuePayload as;
} GSValue;

_Static_assert(offsetof(GSValue, as) == 8, "Unexpected GSValue ABI layout");
_Static_assert(sizeof(GSValue) == 24, "Unexpected GSValue ABI size");

GSValue gs_null(void)
{
    GSValue value = {0};
    value.type = V_NULL;
    return value;
}
