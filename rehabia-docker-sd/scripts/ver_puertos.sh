#!/bin/bash
# Muestra IP interna (por red), estado y puertos publicados de cada contenedor del proyecto.
# Funciona también con los contenedores parados (lee la IP fija de docker-compose.yml).
PROJECT="${1:-rehabia_infra}"

ids=$(docker ps -aq --filter "label=com.docker.compose.project=$PROJECT")
[ -z "$ids" ] && { echo "No hay contenedores del proyecto '$PROJECT'."; exit 1; }

printf "%-24s %-10s %-44s %s\n" "CONTENEDOR" "ESTADO" "IP INTERNA (red)" "ACCESO DESDE ESTE EQUIPO"
docker inspect -f '{{.Name}}|{{.State.Status}}|{{range $n, $c := .NetworkSettings.Networks}}{{with $c.IPAMConfig}}{{.IPv4Address}}{{end}} ({{$n}}) {{end}}|{{range $p, $b := .HostConfig.PortBindings}}{{range $b}}localhost:{{.HostPort}}->{{$p}} {{end}}{{end}}' $ids \
  | sed 's#^/##; s#rehabia_infra_##g' | sort \
  | while IFS='|' read -r name state ips ports; do
      printf "%-24s %-10s %-44s %s\n" "$name" "$state" "$ips" "${ports:--}"
    done

echo
echo "Webs: Dozzle http://localhost:8080 | Adminer http://localhost:8081 | WireGuard http://localhost:51821"
echo "DNS:  dig @localhost -p 5354 srv-db01.rehabia.internal"
echo "Arrancar: cd rehabia-docker && docker compose --env-file .env start   |   Parar: ... stop"
