# ZAP Scanning Report

ZAP by [Checkmarx](https://checkmarx.com/).


## Summary of Alerts

| Risk Level | Number of Alerts |
| --- | --- |
| High | 1 |
| Medium | 0 |
| Low | 0 |
| Informational | 3 |




## Insights

| Level | Reason | Site | Description | Statistic |
| --- | --- | --- | --- | --- |
| Medium | Exceeded High | http://host.docker.internal:8091 | Percentage of responses with status code 4xx | 99 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of responses with status code 2xx | 1 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with content type application/json | 98 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with content type application/vnd.openxmlformats-officedocument.spreadsheetml.sheet | 1 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with method GET | 70 % |
| Info | Informational | http://host.docker.internal:8091 | Percentage of endpoints with method POST | 29 % |
| Info | Informational | http://host.docker.internal:8091 | Count of total endpoints | 71    |
| Info | Informational | http://host.docker.internal:8091 | Percentage of slow responses | 2 % |







## Alerts

| Name | Risk Level | Number of Instances |
| --- | --- | --- |
| SQL Injection | High | 5 |
| A Client Error response code was returned by the server | Informational | 69 |
| Authentication Request Identified | Informational | 2 |
| Non-Storable Content | Informational | Systemic |




## Alert Detail



### [ SQL Injection ](https://www.zaproxy.org/docs/alerts/40018/)



##### High (Medium)

### Description

SQL injection may be possible.

* URL: http://host.docker.internal:8091/api/auth/login
  * Node Name: `http://host.docker.internal:8091/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: `email`
  * Attack: `zaproxy@example.com' OR '1'='1' -- `
  * Evidence: ``
  * Other Info: `The page results were successfully manipulated using the boolean conditions [zaproxy@example.com' AND '1'='1' -- ] and [zaproxy@example.com' OR '1'='1' -- ]
The parameter value being modified was stripped from the HTML output for the purposes of the comparison.
Data was NOT returned for the original parameter.
The vulnerability was detected by successfully retrieving more data than originally returned, by manipulating the parameter.`
* URL: http://host.docker.internal:8091/api/auth/login
  * Node Name: `http://host.docker.internal:8091/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: `password`
  * Attack: `ZAP AND 1=1 -- `
  * Evidence: ``
  * Other Info: `The page results were successfully manipulated using the boolean conditions [ZAP AND 1=1 -- ] and [ZAP AND 1=2 -- ]
The parameter value being modified was stripped from the HTML output for the purposes of the comparison.
Data was returned for the original parameter.
The vulnerability was detected by successfully restricting the data originally returned, by manipulating the parameter.`
* URL: http://host.docker.internal:8091/api/auth/registro
  * Node Name: `http://host.docker.internal:8091/api/auth/registro ()({nombre,email,password})`
  * Method: `POST`
  * Parameter: `nombre`
  * Attack: `John Doe' AND '1'='1' -- `
  * Evidence: ``
  * Other Info: `The page results were successfully manipulated using the boolean conditions [John Doe' AND '1'='1' -- ] and [John Doe' AND '1'='2' -- ]
The parameter value being modified was stripped from the HTML output for the purposes of the comparison.
Data was returned for the original parameter.
The vulnerability was detected by successfully restricting the data originally returned, by manipulating the parameter.`
* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: `deviceUuid`
  * Attack: `John Doe' AND '1'='1' -- `
  * Evidence: ``
  * Other Info: `The page results were successfully manipulated using the boolean conditions [John Doe' AND '1'='1' -- ] and [John Doe' AND '1'='2' -- ]
The parameter value being modified was stripped from the HTML output for the purposes of the comparison.
Data was returned for the original parameter.
The vulnerability was detected by successfully restricting the data originally returned, by manipulating the parameter.`
* URL: http://host.docker.internal:8091/api/usuarios/anonimo
  * Node Name: `http://host.docker.internal:8091/api/usuarios/anonimo ()({deviceUuid,tipoDispositivo})`
  * Method: `POST`
  * Parameter: `tipoDispositivo`
  * Attack: `John Doe' OR '1'='1' -- `
  * Evidence: ``
  * Other Info: `The page results were successfully manipulated using the boolean conditions [John Doe' AND '1'='1' -- ] and [John Doe' OR '1'='1' -- ]
The parameter value being modified was stripped from the HTML output for the purposes of the comparison.
Data was NOT returned for the original parameter.
The vulnerability was detected by successfully retrieving more data than originally returned, by manipulating the parameter.`


Instances: 5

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
* URL: http://host.docker.internal:8091/7444648428269333909
  * Node Name: `http://host.docker.internal:8091/7444648428269333909`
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
* URL: http://host.docker.internal:8091/api/2201909015067233855
  * Node Name: `http://host.docker.internal:8091/api/2201909015067233855`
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
* URL: http://host.docker.internal:8091/api/auth/8367258391778208028
  * Node Name: `http://host.docker.internal:8091/api/auth/8367258391778208028`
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
* URL: http://host.docker.internal:8091/api/historico-congestion/2962760648812738517
  * Node Name: `http://host.docker.internal:8091/api/historico-congestion/2962760648812738517`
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
* URL: http://host.docker.internal:8091/api/reportes-gps/4410834031265028270
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/4410834031265028270`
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
* URL: http://host.docker.internal:8091/api/reportes-gps/eta/3369825568430499243
  * Node Name: `http://host.docker.internal:8091/api/reportes-gps/eta/3369825568430499243`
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
* URL: http://host.docker.internal:8091/api/rutas/10/523215670795178236
  * Node Name: `http://host.docker.internal:8091/api/rutas/10/523215670795178236`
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
* URL: http://host.docker.internal:8091/api/rutas/8173886366935848733
  * Node Name: `http://host.docker.internal:8091/api/rutas/8173886366935848733`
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
* URL: http://host.docker.internal:8091/api/usuarios/7135197998717809704
  * Node Name: `http://host.docker.internal:8091/api/usuarios/7135197998717809704`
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
* URL: http://host.docker.internal:8091/v3/6685481872582446413
  * Node Name: `http://host.docker.internal:8091/v3/6685481872582446413`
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
  * Evidence: `429`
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
  * Evidence: `429`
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


Instances: 69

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


