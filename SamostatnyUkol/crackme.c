#include <stdio.h>
#include <string.h>

int check_password(const char *input) {
    return strcmp(input, "UTB2026FAI") == 0;
}

int main(void) {
    char buf[64];
    printf("Zadejte heslo: ");
    if (fgets(buf, sizeof(buf), stdin) == NULL) return 1;
    buf[strcspn(buf, "\n")] = 0;

    if (check_password(buf)) {
        printf("PRISTUP POVOLEN\n");
    } else {
        printf("PRISTUP ZAMITNUT\n");
    }
    return 0;
}
