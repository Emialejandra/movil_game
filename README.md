# Gravity Ball 👾 

## 1. Descripción del videojuego

**Gravity Ball** es un videojuego desarrollado en Flutter que permite controlar una pelota mediante el movimiento físico del dispositivo móvil, utilizando los sensores integrados del teléfono.

El objetivo principal es desplazar la pelota por diferentes escenarios, recolectar objetivos y monedas, evitar obstáculos y completar los tres niveles disponibles.

El videojuego incorpora elementos interactivos que hacen que la experiencia sea más dinámica, como escudos de protección, un sistema de puntuación, vidas limitadas y escenarios visualmente diferenciados.

### Objetivo del videojuego

El jugador debe completar los tres niveles recolectando cinco objetivos verdes en cada uno, evitando las colisiones con los obstáculos y administrando correctamente sus vidas.

Al completar un nivel, el juego prepara automáticamente el siguiente escenario y restaura las tres vidas del jugador.

### Características principales

- Control de movimiento mediante el sensor de acelerómetro.
- Controles manuales para mover la pelota.
- Tres niveles con escenarios y colores diferentes.
- Sistema de vidas, puntuación y monedas.
- Objetivos verdes que permiten avanzar de nivel.
- Escudos que protegen al jugador de una colisión.
- Obstáculos que aumentan la dificultad.
- Pantallas de transición entre niveles.
- Sistema de victoria y reinicio de partida.

## 2. Sensores utilizados

### Acelerómetro

El videojuego utiliza el **acelerómetro** del dispositivo móvil mediante el paquete `sensors_plus`.

Este sensor permite detectar los cambios de aceleración en los ejes X, Y y Z cuando el usuario inclina o mueve el teléfono.

En Gravity Ball, los valores obtenidos del acelerómetro se utilizan para controlar la dirección y el movimiento de la pelota dentro del escenario.

**Funcionamiento:**

1. El dispositivo detecta el movimiento mediante el acelerómetro.
2. La aplicación recibe los valores de aceleración.
3. Los datos se utilizan para calcular la dirección del movimiento.
4. La pelota se desplaza dentro del escenario según la inclinación del dispositivo.

De esta manera, el jugador puede controlar la pelota de forma interactiva sin depender exclusivamente de botones táctiles.

## Capturas del videojuego

Las capturas se muestran en recuadros con bordes redondeados:

<p align="center">
  <img src="docs/evidences/inicio.jpeg" alt="Menú principal de Gravity Ball" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
  <img src="docs/evidences/inicio_controlManual.jpeg" alt="Controles manuales" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
  <img src="docs/evidences/nivel_1.jpeg" alt="Nivel 1" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
</p>

<p align="center">
  <img src="docs/evidences/nivel_1_terminado.jpeg" alt="Nivel 1 completado" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
  <img src="docs/evidences/nivel_2.jpeg" alt="Nivel 2" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
  <img src="docs/evidences/nivel_2_terminado.jpeg" alt="Nivel 2 completado" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
</p>

<p align="center">
  <img src="docs/evidences/nivel_3.jpeg" alt="Nivel 3" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
  <img src="docs/evidences/game_over.jpeg" alt="Pantalla de fin de partida" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
  <img src="docs/evidences/fin_del_juego.jpeg" alt="Victoria final" width="240" style="border-radius: 16px; border: 2px solid #7c3aed;" />
</p>

**Paquete utilizado:**

`sensors_plus`

Documentación: https://pub.dev/packages/sensors_plus

## 3. Arquitectura de la solución

El proyecto utiliza una arquitectura sencilla basada en la separación de responsabilidades, diferenciando la lógica del videojuego de la interfaz gráfica.

### Estructura del proyecto

```text
flutter_gravity_ball/
│
├── android/
├── ios/
├── lib/
│   ├── main.dart
│   └── game.dart
│
├── test/
│   └── widget_test.dart
│
├── assets/
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

### Descripción de los archivos principales

**main.dart — Interfaz y funcionamiento visual**

Contiene la aplicación principal y se encarga de:

- Mostrar el menú inicial.
- Presentar los elementos visuales del videojuego.
- Dibujar la pelota, los objetivos, las monedas y los obstáculos.
- Mostrar el marcador, las vidas y el nivel actual.
- Gestionar los controles manuales y la información recibida del sensor.
- Controlar las transiciones entre niveles, las pausas y las pantallas finales.

**game.dart — Lógica del videojuego**

Contiene la clase `GravityGame`, responsable de administrar:

- El movimiento y la velocidad de la pelota.
- Las colisiones con los obstáculos.
- La recolección de objetivos y monedas.
- La generación de posiciones aleatorias.
- El funcionamiento de los escudos.
- El sistema de puntuación y vidas.
- La progresión de los tres niveles.
- Las condiciones de victoria y derrota.

**pubspec.yaml — Configuración y dependencias**

Contiene la configuración del proyecto y los paquetes necesarios para su funcionamiento.

### Flujo de funcionamiento

1. El usuario inicia el videojuego.
2. La aplicación muestra el menú principal.
3. Al comenzar, se inicializa el primer nivel.
4. El acelerómetro proporciona los datos de movimiento.
5. La lógica del juego actualiza la posición de la pelota.
6. Se detectan las colisiones y los objetos recolectados.
7. Al conseguir cinco objetivos, se habilita el siguiente nivel.
8. Después de completar los tres niveles, se muestra la pantalla de victoria.

## 4. Tecnologías y herramientas utilizadas

| Tecnología | Función |
|---|---|
| Flutter | Desarrollo de la aplicación móvil. |
| Dart | Lenguaje de programación. |
| Material UI | Componentes de interfaz. |
| sensors_plus | Lectura de los sensores del dispositivo. |
| Android Studio / SDK | Herramientas para compilar la aplicación Android. |
| Visual Studio Code | Edición y desarrollo del proyecto. |

## 5. Instrucciones de instalación y ejecución

### Requisitos previos

Para ejecutar el proyecto se necesita:

- Flutter SDK instalado.
- Dart SDK.
- Android Studio o Visual Studio Code.
- Android SDK configurado.
- Un dispositivo Android físico o un emulador compatible.

### Paso 1. Obtener el proyecto

Clonar el repositorio:

```bash
git clone URL_DEL_REPOSITORIO
```

Ingresar a la carpeta:

```bash
cd flutter_gravity_ball
```

### Paso 2. Instalar las dependencias

Ejecutar:

```bash
flutter pub get
```

### Paso 3. Verificar la configuración

Ejecutar:

```bash
flutter doctor
```

Este comando permite comprobar que Flutter y las herramientas necesarias estén correctamente configuradas.

### Paso 4. Ejecutar el videojuego

Conectar un dispositivo Android o iniciar un emulador y ejecutar:

```bash
flutter run
```

**Nota:** Para probar el control mediante inclinación, se recomienda utilizar un dispositivo Android físico con acelerómetro. El comportamiento del sensor puede variar en los emuladores.

## 6. Generación del APK

Para generar la versión instalable de Android en modo release, ejecutar:

```bash
flutter build apk --release
```

Una vez finalizada la compilación, el archivo APK se encontrará en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Este archivo puede transferirse a un dispositivo Android para instalar y probar el videojuego.

## 7. Pruebas y validación

Durante el desarrollo se realizaron las siguientes verificaciones:

- Análisis estático del código mediante `flutter analyze`.
- Pruebas automatizadas mediante `flutter test`.
- Verificación del movimiento de la pelota.
- Comprobación de las colisiones y el sistema de vidas.
- Validación de la recolección de objetivos y monedas.
- Comprobación de las transiciones entre los tres niveles.
- Verificación de la restauración de las tres vidas al avanzar de nivel.
- Generación de la aplicación Android mediante APK release.

## 8. Conclusión

Gravity Ball demuestra la aplicación práctica de Flutter y Dart en el desarrollo de videojuegos móviles, integrando el uso de sensores físicos para mejorar la interacción entre el usuario y la aplicación.

El proyecto permite comprender cómo obtener datos del acelerómetro, procesar movimientos, administrar estados de juego, detectar colisiones y organizar la lógica de una aplicación mediante clases y responsabilidades diferenciadas.

Además, la implementación de niveles, obstáculos, monedas, escudos y un sistema de vidas permite desarrollar una experiencia interactiva y progresiva para el usuario.


## 9. APK

En el siguiente enlace se encuentra disponible la APK para descargar:

[Descargar Gravity Ball APK](https://epnecuador-my.sharepoint.com/:u:/r/personal/emilia_tana_epn_edu_ec/_layouts/15/onedrive.aspx?id=%2Fpersonal%2Femilia%5Ftana%5Fepn%5Fedu%5Fec%2FDocuments%2FMoviles%2FGravity%5FBall%5FETana%2Eapk&parent=%2Fpersonal%2Femilia%5Ftana%5Fepn%5Fedu%5Fec%2FDocuments%2FMoviles&share=cQp0mxhfc0cBRZRXi89MeLczEgUDazbOYqHr5kmod7mE1GqLiQ)

---

**Proyecto académico:** Gravity Ball  
**Plataforma:** Android  
**Framework:** Flutter  
**Lenguaje:** Dart
