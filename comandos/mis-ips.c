// Muestra las IPv4 del teléfono, una por línea: "interfaz ip".
// Termux no puede usar ifconfig (Android bloquea /proc/net/dev), pero sí getifaddrs.
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <netinet/in.h>
#include <stdio.h>

int main(void) {
    struct ifaddrs *lista;
    if (getifaddrs(&lista) != 0) {
        perror("getifaddrs");
        return 1;
    }
    for (struct ifaddrs *i = lista; i; i = i->ifa_next) {
        if (!i->ifa_addr || i->ifa_addr->sa_family != AF_INET) continue;
        char ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &((struct sockaddr_in *)i->ifa_addr)->sin_addr, ip, sizeof ip);
        printf("%s %s\n", i->ifa_name, ip);
    }
    freeifaddrs(lista);
    return 0;
}
