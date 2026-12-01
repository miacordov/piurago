# ZAP Scanning Report

ZAP by [Checkmarx](https://checkmarx.com/).


## Summary of Alerts

| Risk Level | Number of Alerts |
| --- | --- |
| High | 0 |
| Medium | 0 |
| Low | 1 |
| Informational | 4 |




## Insights

| Level | Reason | Site | Description | Statistic |
| --- | --- | --- | --- | --- |
| Medium | Exceeded High | http://host.docker.internal:8091 | Percentage of responses with status code 4xx | 99 % |
| Low | Warning |  | ZAP warnings logged - see the zap.log file for details | 2    |
| Info | Informational |  | Percentage of network failures | 1 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of responses with status code 2xx | 1 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with content type application/json | 100 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with method GET | 69 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with method POST | 30 % |
| Info | Informational | http://host.docker.internal:8091 | Count of total endpoints | 63    |
| Info | Exceeded Low | http://host.docker.internal:8091 | Percentage of slow responses | 32 % |







## Alerts

| Name | Risk Level | Number of Instances |
| --- | --- | --- |
| Cross-Origin-Resource-Policy Header Missing or Invalid | Low | Systemic |
| A Client Error response code was returned by the server | Informational | 61 |
| Authentication Request Identified | Informational | 2 |
| Non-Storable Content | Informational | Systemic |
| Session Management Response Identified | Informational | 1 |




## Alert Detail



### [ Cross-Origin-Resource-Policy Header Missing or Invalid ](https://www.zaproxy.org/docs/alerts/90004/)



##### Low (Medium)

### Description

Cross-Origin-Resource-Policy header is an opt-in header designed to counter side-channels attacks like Spectre. Resource should be specifically set as shareable amongst different origins.

* URL: http://host.docker.internal:8091/api/rutas
  * Node Name: `http://host.docker.internal:8091/api/rutas`
  * Method: `GET`
  * Parameter: `Cross-Origin-Resource-Policy`
  * Attack: ``
  * Evidence: ``
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10
  * Node Name: `http://host.docker.internal:8091/api/rutas/10`
  * Method: `GET`
  * Parameter: `Cross-Origin-Resource-Policy`
  * Attack: ``
  * Evidence: ``
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/posiciones
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/posiciones`
  * Method: `GET`
  * Parameter: `Cross-Origin-Resource-Policy`
  * Attack: ``
  * Evidence: ``
  * Other Info: ``
* URL: http://host.docker.internal:8091/v3/api-docs
  * Node Name: `http://host.docker.internal:8091/v3/api-docs`
  * Method: `GET`
  * Parameter: `Cross-Origin-Resource-Policy`
  * Attack: ``
  * Evidence: ``
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: `Cross-Origin-Resource-Policy`
  * Attack: ``
  * Evidence: ``
  * Other Info: ``

Instances: Systemic


### Solution

Ensure that the application/web server sets the Cross-Origin-Resource-Policy header appropriately, and that it sets the Cross-Origin-Resource-Policy header to 'same-origin' for all web pages.
'same-site' is considered as less secured and should be avoided.
If resources must be shared, set the header to 'cross-origin'.
If possible, ensure that the end user uses a standards-compliant and modern web browser that supports the Cross-Origin-Resource-Policy header (https://caniuse.com/mdn-http_headers_cross-origin-resource-policy).

### Reference


* [ https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Cross-Origin-Embedder-Policy ](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Cross-Origin-Embedder-Policy)


#### CWE Id: [ 693 ](https://cwe.mitre.org/data/definitions/693.html)


#### WASC Id: 14

#### Source ID: 3

### [ A Client Error response code was returned by the server ](https://www.zaproxy.org/docs/alerts/100000/)



##### Informational (High)

### Description

A response code of 400 was returned by the server.
This may indicate that the application is failing to handle unexpected input correctly.
Raised by the 'Alert on HTTP Response Code Error' script

* URL: http://host.docker.internal:8091
  * Node Name: `http://host.docker.internal:8091`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/
  * Node Name: `http://host.docker.internal:8091/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/7202430303865976878
  * Node Name: `http://host.docker.internal:8091/7202430303865976878`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api
  * Node Name: `http://host.docker.internal:8091/api`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/
  * Node Name: `http://host.docker.internal:8091/api/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/4831556400317993706
  * Node Name: `http://host.docker.internal:8091/api/4831556400317993706`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth
  * Node Name: `http://host.docker.internal:8091/api/auth`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/
  * Node Name: `http://host.docker.internal:8091/api/auth/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/8265014511197845225
  * Node Name: `http://host.docker.internal:8091/api/auth/8265014511197845225`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/actuator/health
  * Node Name: `http://host.docker.internal:8091/api/auth/actuator/health`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/2770926007192642161
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/2770926007192642161`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/resumen%3FfranjaHoraria=franjaHoraria&diaSemana=diaSemana
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/resumen (diaSemana,franjaHoraria)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/resumen/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/resumen/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/ruta
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/ruta`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/ruta/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/ruta/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/ruta/10/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/ruta/10/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `405`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps/
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps/7777440966972135064
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/7777440966972135064`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps/eta
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/eta`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps/eta/
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/eta/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps/eta/10/
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/eta/10/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps/eta/4530901426850595961
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/eta/4530901426850595961`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/
  * Node Name: `http://host.docker.internal:8091/api/rutas/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/905334930695888673
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/905334930695888673`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/paraderos/
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/paraderos/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/posiciones/
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/posiciones/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/4900346657013819479
  * Node Name: `http://host.docker.internal:8091/api/rutas/4900346657013819479`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios
  * Node Name: `http://host.docker.internal:8091/api/usuarios`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios/
  * Node Name: `http://host.docker.internal:8091/api/usuarios/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios/7643727235012644464
  * Node Name: `http://host.docker.internal:8091/api/usuarios/7643727235012644464`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/v3
  * Node Name: `http://host.docker.internal:8091/v3`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/v3/
  * Node Name: `http://host.docker.internal:8091/v3/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/v3/398489190419906920
  * Node Name: `http://host.docker.internal:8091/v3/398489190419906920`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/v3/api-docs/
  * Node Name: `http://host.docker.internal:8091/v3/api-docs/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/login
  * Node Name: `http://host.docker.internal:8091/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/login
  * Node Name: `http://host.docker.internal:8091/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/login
  * Node Name: `http://host.docker.internal:8091/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `429`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/login/
  * Node Name: `http://host.docker.internal:8091/api/auth/login/ ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/registro
  * Node Name: `http://host.docker.internal:8091/api/auth/registro ()({nombre,email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/registro
  * Node Name: `http://host.docker.internal:8091/api/auth/registro ()({nombre,email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `429`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/auth/registro/
  * Node Name: `http://host.docker.internal:8091/api/auth/registro/ ()({nombre,email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/recalcular%3FidRuta=10&franjaHoraria=franjaHoraria&diaSemana=diaSemana
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/recalcular (diaSemana,franjaHoraria,idRuta)`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `403`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/recalcular-todas
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/recalcular-todas`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `403`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/recalcular-todas/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/recalcular-todas/`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/recalcular/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/recalcular/`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-comunidad
  * Node Name: `http://host.docker.internal:8091/api/reportes-comunidad ()({tipo,idRuta,descripcion,latitud,longitud})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-comunidad/
  * Node Name: `http://host.docker.internal:8091/api/reportes-comunidad/ ()({tipo,idRuta,descripcion,latitud,longitud})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `429`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios/anonimo/
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo/ ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/computeMetadata/v1/
  * Node Name: `http://host.docker.internal:8091/computeMetadata/v1/ ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/latest/meta-data/
  * Node Name: `http://host.docker.internal:8091/latest/meta-data/ ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/metadata/instance
  * Node Name: `http://host.docker.internal:8091/metadata/instance ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/metadata/v1
  * Node Name: `http://host.docker.internal:8091/metadata/v1 ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/opc/v1/instance/
  * Node Name: `http://host.docker.internal:8091/opc/v1/instance/ ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/opc/v2/instance/
  * Node Name: `http://host.docker.internal:8091/opc/v2/instance/ ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/openstack/latest/meta_data.json
  * Node Name: `http://host.docker.internal:8091/openstack/latest/meta_data.json ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``


Instances: 61

### Solution



### Reference



#### CWE Id: [ 388 ](https://cwe.mitre.org/data/definitions/388.html)


#### WASC Id: 20

#### Source ID: 4

### [ Authentication Request Identified ](https://www.zaproxy.org/docs/alerts/10111/)



##### Informational (Low)

### Description

The given request has been identified as an authentication request. The 'Other Info' field contains a set of key=value lines which identify any relevant fields. If the request is in a context which has an Authentication Method set to "Auto-Detect" then this rule will change the authentication to match the request identified.

* URL: http://host.docker.internal:8091/api/auth/registro
  * Node Name: `http://host.docker.internal:8091/api/auth/registro ()({nombre,email,password})`
  * Method: `POST`
  * Parameter: `email`
  * Attack: ``
  * Evidence: `password`
  * Other Info: `userParam=email
userValue=zaproxy@example.com
passwordParam=password`
* URL: http://host.docker.internal:8091/api/auth/login
  * Node Name: `http://host.docker.internal:8091/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: `email`
  * Attack: ``
  * Evidence: `password`
  * Other Info: `userParam=email
userValue=zaproxy@example.com
passwordParam=password`


Instances: 2

### Solution

This is an informational alert rather than a vulnerability and so there is nothing to fix.

### Reference


* [ https://www.zaproxy.org/docs/desktop/addons/authentication-helper/auth-req-id/ ](https://www.zaproxy.org/docs/desktop/addons/authentication-helper/auth-req-id/)



#### Source ID: 3

### [ Non-Storable Content ](https://www.zaproxy.org/docs/alerts/10049/)



##### Informational (Medium)

### Description

The response contents are not storable by caching components such as proxy servers. If the response does not contain sensitive, personal or user-specific information, it may benefit from being stored and cached, to improve performance.

* URL: http://host.docker.internal:8091/v3/api-docs
  * Node Name: `http://host.docker.internal:8091/v3/api-docs`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/recalcular%3FidRuta=10&franjaHoraria=franjaHoraria&diaSemana=diaSemana
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/recalcular (diaSemana,franjaHoraria,idRuta)`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/recalcular-todas
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/recalcular-todas`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-comunidad
  * Node Name: `http://host.docker.internal:8091/api/reportes-comunidad ()({tipo,idRuta,descripcion,latitud,longitud})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``

Instances: Systemic


### Solution

The content may be marked as storable by ensuring that the following conditions are satisfied:
The request method must be understood by the cache and defined as being cacheable ("GET", "HEAD", and "POST" are currently defined as cacheable)
The response status code must be understood by the cache (one of the 1XX, 2XX, 3XX, 4XX, or 5XX response classes are generally understood)
The "no-store" cache directive must not appear in the request or response header fields
For caching by "shared" caches such as "proxy" caches, the "private" response directive must not appear in the response
For caching by "shared" caches such as "proxy" caches, the "Authorization" header field must not appear in the request, unless the response explicitly allows it (using one of the "must-revalidate", "public", or "s-maxage" Cache-Control response directives)
In addition to the conditions above, at least one of the following conditions must also be satisfied by the response:
It must contain an "Expires" header field
It must contain a "max-age" response directive
For "shared" caches such as "proxy" caches, it must contain a "s-maxage" response directive
It must contain a "Cache Control Extension" that allows it to be cached
It must have a status code that is defined as cacheable by default (200, 203, 204, 206, 300, 301, 404, 405, 410, 414, 501).

### Reference


* [ https://datatracker.ietf.org/doc/html/rfc7234 ](https://datatracker.ietf.org/doc/html/rfc7234)
* [ https://datatracker.ietf.org/doc/html/rfc7231 ](https://datatracker.ietf.org/doc/html/rfc7231)
* [ https://www.w3.org/Protocols/rfc2616/rfc2616-sec13.html ](https://www.w3.org/Protocols/rfc2616/rfc2616-sec13.html)


#### CWE Id: [ 524 ](https://cwe.mitre.org/data/definitions/524.html)


#### WASC Id: 13

#### Source ID: 3

### [ Session Management Response Identified ](https://www.zaproxy.org/docs/alerts/10112/)



##### Informational (Medium)

### Description

The given response has been identified as containing a session management token. The 'Other Info' field contains a set of header tokens that can be used in the Header Based Session Management Method. If the request is in a context which has a Session Management Method set to "Auto-Detect" then this rule will change the session management to use the tokens identified.

* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: `token`
  * Attack: ``
  * Evidence: `token`
  * Other Info: `json:token`


Instances: 1

### Solution

This is an informational alert rather than a vulnerability and so there is nothing to fix.

### Reference


* [ https://www.zaproxy.org/docs/desktop/addons/authentication-helper/session-mgmt-id/ ](https://www.zaproxy.org/docs/desktop/addons/authentication-helper/session-mgmt-id/)



#### Source ID: 3


