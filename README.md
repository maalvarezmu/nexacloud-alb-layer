# NexaCloud — Capa de balanceo de carga en AWS

![AWS](https://img.shields.io/badge/AWS-232F3E?style=flat&logo=amazonaws&logoColor=white)
![EC2](https://img.shields.io/badge/EC2-FF9900?style=flat&logo=amazonec2&logoColor=white)
![Lambda](https://img.shields.io/badge/Lambda-FF9900?style=flat&logo=awslambda&logoColor=white)
![S3](https://img.shields.io/badge/S3-569A31?style=flat&logo=amazons3&logoColor=white)
![HTML5](https://img.shields.io/badge/HTML5-E34F26?style=flat&logo=html5&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat)

Capa del balanceador de carga del proyecto **Migración de la intranet NexaCloud**, del curso Servicios en la Nube (Universidad Nacional de Colombia, sede Medellín, 2026-2). El proyecto completo se desarrolló en equipo de 3 sobre AWS Learner Lab; este repositorio contiene **la parte que yo construí** (balanceador, servidores secundarios y página de error) y la estimación de costos de toda la arquitectura. El código fuente de la aplicación web se encuentra en mi [fork del código de la página](https://github.com/maalvarezmu/servicios-nube-proyecto-2026) compartido por el monitor.

## Qué hace

**Reparto de tráfico ponderado** - Un Application Load Balancer público recibe HTTP en el puerto 80 y reparte cada solicitud entre tres destinos con el mismo peso, de forma aleatoria.

**Dos servidores EC2 independientes** - Cada uno responde con una página diseñada a mano que muestra el ID único de su instancia (`i-...`), para comprobar visualmente qué servidor atendió.

**Página de error estática desde S3** - El tercer destino es una función Lambda que lee `error.html` de un bucket S3 privado y lo devuelve al balanceador.

**Seguridad por capas** - Security groups encadenados (las instancias solo aceptan tráfico del balanceador) y bucket con *Block Public Access* activo.

## Vista previa

![Servidores](./docs/img/pantallazo-1.jpeg)
![Página de error](./docs/img/pantallazo-2.jpeg)

## Arquitectura

![Arquitectura](./docs/img/diagrama.png)

| Componente | Configuración |
|---|---|
| Application Load Balancer | Público, listener HTTP :80, acción *forward* a 3 target groups con peso 1 cada uno |
| Target group 1 y 2 | Tipo *instance*, una EC2 `t2.micro` cada uno, puerto 80 |
| Target group 3 | Tipo *Lambda*, función que sirve `error.html` |
| Bucket S3 | Privado (Block Public Access), contiene `error.html` |
| Lambda | Lee el objeto de S3 y responde en el formato que espera el ALB; usa el rol de ejecución disponible en el Learner Lab |

> El proyecto completo se repartió entre tres laboratorios de AWS Learner Lab (aplicación + RDS + monitoreo, APIs + Lambdas + imágenes, y esta capa). 

## Estructura del repositorio

```
.
├── README.md
├── web/
│   ├── server-1.sh          # Página del servidor 1
│   ├── server-2.sh          # Página del servidor 2
│   └── error.html             # Página de error (se sube a S3)
├── lambda/
│   └── error-page.py            # Código de la Lambda que sirve error.html
└── docs/
    ├── aws-pricing-calculator.pdf
    └── img/                   # Diagramas y capturas
```

## Cómo reproducirlo

1. **S3:** crea un bucket con *Block Public Access* activo y sube `web/error.html`.
2. **Lambda:** crea la función con el código de `lambda/error-page.py` y configura como variables de entorno el bucket y la llave del objeto.
3. **Security groups:**
   - `SG-ALB`: entrada TCP 80 desde `0.0.0.0/0`.
   - `SG-EC2-Secundarias`: entrada TCP 80 **solo desde `SG-ALB`**.
4. **EC2:** lanza dos instancias `t2.micro` con `SG-EC2-Secundarias`, sirviendo `web/server-1.sh` y `web/server-2.sh` en el puerto 80.
5. **Target groups:** uno por cada EC2 (tipo *instance*) y uno de tipo *Lambda*. Concede al servicio de Elastic Load Balancing permiso para invocar la función.
6. **ALB:** crea el balanceador público, listener HTTP :80 con acción *forward* a los tres target groups, **peso 1 en cada uno**.

## Verificación

Para comprobar qué destino responde, reemplaza `<DNS_DEL_ALB>` por el DNS de tu balanceador y ejecuta:

```bash
for i in {1..9}; do curl -s "http://<DNS_DEL_ALB>" | grep -iE "i-[0-9a-f]{17}|Error"; sleep 0.5; done
```

Cada solicitud muestra el ID de la instancia que respondió o `Error` si respondió la página de error.


![Ejemplo de salida por consola](./docs/img/pantallazo-3.jpeg)

## Seguridad

| Recurso | Regla |
|---|---|
| `SG-ALB` | TCP 80 desde Internet (es el único punto de entrada público de esta capa) |
| `SG-EC2-Secundarias` | TCP 80 únicamente desde `SG-ALB`; ningún acceso directo desde Internet a la aplicación |
| Bucket de error | *Block Public Access* activo; solo la Lambda lo lee mediante su rol de ejecución |

## Costos (estimación a 6 meses)

Estimación de **toda la arquitectura del proyecto** (11 servicios, us-east-1, On-Demand) con AWS Pricing Calculator ([exportación](./docs/calculator.pdf)). Los componentes de esta capa son las EC2 secundarias, el ALB, el bucket de error y la Lambda de error.

| Servicio | Configuración | USD/mes | USD/6 meses |
|---|---|---|---|
| EC2 (app principal) | 1 × t3.micro + 8 GB gp3 | 8.23 | 49.38 |
| EC2 (secundarias) | 2 × t2.micro + 8 GB gp3 c/u | 18.22 | 109.32 |
| RDS PostgreSQL | db.t4g.micro, 20 GB gp3, Single-AZ | 13.98 | 83.88 |
| Application Load Balancer | 1 ALB | 16.46 | 98.76 |
| API Gateway | ~100 000 peticiones/mes | 0.35 | 2.10 |
| Lambda | 3 funciones, ~100 000 invocaciones/mes | 0.00 | 0.00 |
| S3 (imágenes + error) | 2 buckets, 10 GB c/u | 0.46 | 2.76 |
| CloudWatch + SNS | 1 alarma + 100 correos | 0.10 | 0.60 |
| IPv4 públicas | 5 (3 EC2 + 2 del ALB) | 18.25 | 109.50 |
| **Total** | | **76.05** | **456.30** |

> Nota: la entrega original del curso contaba 3 IPv4 públicas (USD 68.75/mes). Un ALB usa una IPv4 pública por zona de disponibilidad (mínimo 2), así que aquí se recalcula con 5. 

## Construido con

- [Elastic Load Balancing (ALB)](https://aws.amazon.com/elasticloadbalancing/) — Balanceo de carga
- [Amazon EC2](https://aws.amazon.com/ec2/) — Servidores web
- [AWS Lambda](https://aws.amazon.com/lambda/) y [Amazon S3](https://aws.amazon.com/s3/) — Página de error
- HTML/CSS — Páginas de los servidores

## Contexto y créditos

Proyecto académico en grupo de 3 (Servicios en la Nube, UNAL Medellín). La aplicación web de la intranet y el enunciado los entregó la empresa/curso y **no se incluyen** en este repositorio. Las demás capas (aplicación, base de datos, APIs, monitoreo) las construyeron mis compañeros Efraín Gómez Ramírez y Michael Moreno Valoyes.

## Licencia

Los códigos incluidos en este repositorio están bajo la Licencia MIT. Para más información, consulta el archivo [LICENSE](LICENSE).
