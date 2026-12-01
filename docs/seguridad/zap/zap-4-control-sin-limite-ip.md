# ZAP Scanning Report

ZAP by [Checkmarx](https://checkmarx.com/).


## Summary of Alerts

| Risk Level | Number of Alerts |
| --- | --- |
| High | 1 |
| Medium | 0 |
| Low | 1 |
| Informational | 4 |




## Insights

| Level | Reason | Site | Description | Statistic |
| --- | --- | --- | --- | --- |
| Medium | Exceeded High | http://host.docker.internal:8091 | Percentage of responses with status code 4xx | 94 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of responses with status code 2xx | 5 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with content type application/json | 98 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with content type application/vnd.openxmlformats-officedocument.spreadsheetml.sheet | 1 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with method GET | 70 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with method POST | 29 % |
| Info | Informational | http://host.docker.internal:8091 | Count of total endpoints | 71    |
| Info | Exceeded Low | http://host.docker.internal:8091 | Percentage of slow responses | 5 % |







## Alerts

| Name | Risk Level | Number of Instances |
| --- | --- | --- |
| SQL Injection | High | 1 |
| A Server Error response code was returned by the server | Low | 1 |
| A Client Error response code was returned by the server | Informational | 67 |
| Authentication Request Identified | Informational | 2 |
| Non-Storable Content | Informational | Systemic |
| Session Management Response Identified | Informational | 1 |




## Alert Detail



### [ SQL Injection ](https://www.zaproxy.org/docs/alerts/40018/)



##### High (Medium)

### Description

SQL injection may be possible.

* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: `tipoDispositivo`
  * Attack: `John Doe OR 1=1 -- `
  * Evidence: ``
  * Other Info: `The page results were successfully manipulated using the boolean conditions [John Doe AND 1=1 -- ] and [John Doe OR 1=1 -- ]
The parameter value being modified was stripped from the HTML output for the purposes of the comparison.
Data was NOT returned for the original parameter.
The vulnerability was detected by successfully retrieving more data than originally returned, by manipulating the parameter.`


Instances: 1

### Solution

Do not trust client side input, even if there is client side validation in place.
In general, type check all data on the server side.
If the application uses JDBC, use PreparedStatement or CallableStatement, with parameters passed by '?'
If the application uses ASP, use ADO Command Objects with strong type checking and parameterized queries.
If database Stored Procedures can be used, use them.
Do *not* concatenate strings into queries in the stored procedure, or use 'exec', 'exec immediate', or equivalent functionality!
Do not create dynamic SQL queries using simple string concatenation.
Escape all data received from the client.
Apply an 'allow list' of allowed characters, or a 'deny list' of disallowed characters in user input.
Apply the principle of least privilege by using the least privileged database user possible.
In particular, avoid using the 'sa' or 'db-owner' database users. This does not eliminate SQL injection, but minimizes its impact.
Grant the minimum database access that is necessary for the application.

### Reference


* [ https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html ](https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html)


#### CWE Id: [ 89 ](https://cwe.mitre.org/data/definitions/89.html)


#### WASC Id: 19

#### Source ID: 1

### [ A Server Error response code was returned by the server ](https://www.zaproxy.org/docs/alerts/100000/)



##### Low (High)

### Description

A response code of 500 was returned by the server.
This may indicate that the application is failing to handle unexpected input correctly.
Raised by the 'Alert on HTTP Response Code Error' script

* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `500`
  * Other Info: ``


Instances: 1

### Solution



### Reference



#### CWE Id: [ 388 ](https://cwe.mitre.org/data/definitions/388.html)


#### WASC Id: 20

#### Source ID: 4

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
* URL: http://host.docker.internal:8091/6102218371079813113
  * Node Name: `http://host.docker.internal:8091/6102218371079813113`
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
* URL: http://host.docker.internal:8091/api/345319084405885972
  * Node Name: `http://host.docker.internal:8091/api/345319084405885972`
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
* URL: http://host.docker.internal:8091/api/auth/7914732355344382187
  * Node Name: `http://host.docker.internal:8091/api/auth/7914732355344382187`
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
* URL: http://host.docker.internal:8091/api/historico-congestion/3059474836393126545
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/3059474836393126545`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/exportar/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/exportar/`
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
* URL: http://host.docker.internal:8091/api/historico-congestion/velocidades%3FfranjaHoraria=franjaHoraria&diaSemana=diaSemana
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/velocidades (diaSemana,franjaHoraria)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/historico-congestion/velocidades/
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/velocidades/`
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
* URL: http://host.docker.internal:8091/api/reportes-gps/4651187050896541198
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/4651187050896541198`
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
* URL: http://host.docker.internal:8091/api/reportes-gps/eta/1683139709545966397
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/eta/1683139709545966397`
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
* URL: http://host.docker.internal:8091/api/rutas/10/2667935809125542133
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/2667935809125542133`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/eta%3Fparadero=http%253A%252F%252Fwww.google.com%252F
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/eta (paradero)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/eta%3Fparadero=10
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/eta (paradero)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `404`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/rutas/10/eta/
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/eta/`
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
* URL: http://host.docker.internal:8091/api/rutas/6911055759103588129
  * Node Name: `http://host.docker.internal:8091/api/rutas/6911055759103588129`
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
* URL: http://host.docker.internal:8091/api/usuarios/6294981219316155495
  * Node Name: `http://host.docker.internal:8091/api/usuarios/6294981219316155495`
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
* URL: http://host.docker.internal:8091/v3/7024812221437194669
  * Node Name: `http://host.docker.internal:8091/v3/7024812221437194669`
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
* URL: http://host.docker.internal:8091/api/reportes-gps
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps ()({idRuta,latitud,longitud})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps/
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/ ()({idRuta,latitud,longitud})`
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


Instances: 67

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
* URL: http://host.docker.internal:8091/api/reportes-comunidad
  * Node Name: `http://host.docker.internal:8091/api/reportes-comunidad ()({tipo,idRuta,descripcion,latitud,longitud})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: http://host.docker.internal:8091/api/reportes-gps
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps ()({idRuta,latitud,longitud})`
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


