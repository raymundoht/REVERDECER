# Guía de estilo

Fuente: láminas de `imagenes de referencia/00_Laminas/`, analizadas con Gemini y contrastadas. Las láminas no traen texto ni cotas: **todas las medidas y colores son estimados**. Taller, robot y valle aún no están analizados.

## Reglas generales
- Aspecto de juguete de vinilo: formas gruesas, bordes redondeados, sin suciedad ni detalles finos.
- Colores planos y mates. Solo brillan el visor, el vidrio, el PET y el metal.
- Un material de paleta compartido, más otro para transparentes y otro para el visor y la luz. Transparencias simples, sin refracción.
- Suavizado con pocos polígonos: cilindros de 12 a 16 lados.

## Astronauta
Mide 1.80 m sin la antena (unos 2.8 cabezas de alto). Láminas 01 a 04 y 07.

| Pieza | Forma y medida (m) | Color | Rugosidad |
|---|---|---|---|
| Casco | Esfera, 0.70 de ancho | Crema `#F2CEB0` | 0.70 |
| Visor | Óvalo convexo, 0.50 x 0.44 | `#1E2E3B`, reflejo `#4CE6FF` | 0.10 |
| Aro del visor, collarín y antena | Aro grueso; dos anillos apilados; tallo curvo con bola de 0.10 | Naranja `#E8762C` (el tallo es crema) | 0.60 |
| Torso | Redondeado, 0.60 de ancho, panel en el pecho | Crema | 0.70 |
| Cinturón, bandas y suelas | Bandas en brazos y tobillos; hebilla rectangular | `#4E4845` | 0.75 |
| Brazos y guantes | Tubos de 0.18; guantes inflados | Crema; guantes `#4E4845` | 0.75 |
| Piernas y botas | 0.56 de alto; pierna de 0.30; bota de 0.35 x 0.45 | Crema | 0.70 |

**Mochila**, pieza separada (se podrá mejorar): caja redondeada de 0.55 x 0.47 x 0.24, verde `#497B74`; brote de dos hojas `#A9CA6E`; luz superior `#4CE6FF` emisiva; bloques laterales crema. Debajo, rollo de 0.66 de ancho y 0.20 de diámetro, `#C8612C`, con dos correas.

**Huesos:** cadera, columna, pecho, cuello, cabeza y antena; por lado, hombro, brazo, antebrazo, mano, muslo, pierna y pie. La pinza se une a la mano derecha.

**Presupuesto:** 5000-7000 triángulos, más 2000 de la mochila.

## Pinza
Largo total de 1.00 m. Láminas 05 y 06.

| Pieza | Forma y medida (m) | Color | Material |
|---|---|---|---|
| Carcasa | Pistola redondeada, 0.18 | Crema `#EAD4B8`, placa ovalada `#26967D` | Mate, 0.40 |
| Empuñadura | Inclinada 15°, 0.12 x 0.065, tope crema | `#4A494B` | Goma, 0.65 |
| Gatillo | Paleta curva, 0.08 | Naranja `#F07418` | Mate, 0.40 |
| Tubo | Recto, 0.45 x 0.038, con un collar verde en cada extremo | Plata `#B8B0B2` | Metálico 0.9, 0.30 |
| Cabezal | Dos discos crema con botón naranja | Bloque `#77A892` | Mate, 0.40 |
| Mordazas | Dos brazos en C, 0.21 de alcance, apertura de 0.18-0.23 | `#4A494B`, almohadillas `#2FB192` | Goma, 0.65 |

**Articulaciones:** gatillo (20°), dos mordazas que giran en sentidos opuestos sobre el botón (unos 25°) y un punto de sujeción entre las almohadillas.

**Presupuesto:** 1200-1800 triángulos.

## Residuos
Lámina 08. Medidas a tamaño real; en el juego se multiplican por **1.5** para que se vean bien (ajustable). Cada uno es una sola malla de 300-600 triángulos.

| Material | Residuo | Medida real (m) | Color |
|---|---|---|---|
| Metal | Lata roja aplastada, de pie | 0.13 x 0.075 | `#DF4226`, franja `#EFE1C7` |
| Metal | Lata azul aplastada, tumbada | 0.13 x 0.075 | `#3E70E2` |
| Metal | Conserva abierta con tapa doblada | 0.14 x 0.095 | `#B8ACA0` |
| Vidrio | Botella | 0.23 x 0.08 | `#4FB89A` |
| Vidrio | Frasco ancho sin tapa | 0.13 x 0.12 | `#5BC2AE` |
| Vidrio | Tres fragmentos de cantos redondeados | 0.16 x 0.10 | `#6CD6BE` |
| Plástico | Botella PET aplastada, tumbada | 0.21 x 0.08 | `#9AC2EE`, tapón `#F27D16` |
| Plástico | Bidón con asa | 0.26 x 0.19 x 0.11 | `#FFC01A`, tapón `#F27D16` |
| Plástico | Vaso aplastado con tapa | 0.14 x 0.095 | `#F06E12`, tapa `#EAD9C3` |

- **Identificar el material de un vistazo:** metal con bordes plateados, vidrio verde translúcido, plástico azul claro, amarillo o naranja.
- **Metal:** aluminio metálico 0.85 y rugosidad 0.30; partes pintadas, 0.25 y 0.40.
- **Vidrio y PET:** opacidad de 0.55-0.70 y 0.65-0.75; rugosidad de 0.10 y 0.20.
- **Plástico opaco:** rugosidad 0.45.
- El bidón no cabe de frente en la mordaza: se sujeta por el asa o el tapón.

## Diferencias entre láminas y criterio
- **Dedos:** 4 en el cuerpo entero y 5 en la lámina del guante. Se usan 4.
- **Pecho:** panel en cuadrícula o liso. Se usa el de la lámina 01.
- **Tope de la pinza:** crema o verde. Se usa crema, como en la lámina 05.
- **Escáner de la lámina 04:** es otra herramienta; no entra en el MVP.
