# PROYECTO FINAL INFORMÁTICA II
## ☠️ Destino Fatal ☠️
Nuestro proyecto trata de un juego desarrollado en Arduino y Processing con temática de supervivencia y esquive. Inspirado en el juego llamado "Undertale".
Nuestro personaje queda encerrado en un cuadro blanco sin escapatoria, donde es atacado de distintas maneras por todos lados, hasta perder la totalidad de sus vidas.

* Contiene una presentacion inicial, donde se adentra un poco de lo que sucede en el escenario del juego.
  
  Se encuentran con 2 personajes hablando con el jugador donde dicen unas pocas lineas de texto cada uno y desaparecen en la oscuridad.

  <img width="1239" height="737" alt="image" src="https://github.com/user-attachments/assets/1ee94c1f-de55-4d74-a5ec-3c5a23c7d20b" />

  
* Pasando a un menú donde se puede elegir entre 4 personajes distintos.
  
  Los 4 personajes van rotando en un estilo de "menú de carruzel", cada uno con su nombre y con estilo pixel art.

  <img width="1243" height="742" alt="image" src="https://github.com/user-attachments/assets/272e70eb-2b7e-4b93-ba54-42520e27440f" />

  
* Luego de elegir el personaje pasa al juego, donde se debe esquivar gran cantidad de ataques para sobrevivivir el mayor tiempo posible.

Ataque 1 (HUESOS): Se crea un pasillo entre montones de huesos donde suben y bajan de forma ondulatoria, dejando espacio para que el personaje pase.

<img width="180" height="27" alt="hueso" src="https://github.com/user-attachments/assets/b48e8a1e-af7c-4833-8a42-bc0f7a985307" />


Ataque 2 (Cruz): Un rayo persigue al personaje en forma de (+), hasta que se frena y larga un poder mucho mas fuerte que ocupa gran cantidad del escenario donde el personaje se mueve.

<img width="136" height="96" alt="image" src="https://github.com/user-attachments/assets/815997c8-eee7-4475-9755-03f406a3b69b" />


Ataque 3 (Cuchillos): De cualquiera de los lados del cuadrado, aparece un puñado de cuchillos y atraviesan la caja. Se calcula un espacio al azar para que el personaje pueda pasar entre ellos.

<img width="84" height="36" alt="cuchillo" src="https://github.com/user-attachments/assets/6a45b7fd-a51f-4f73-a26a-cac601f7124d" />


Ataque 4 (Bola de Fuego): Este ataque fue hecho con CALCULO NUMÉRICO. Consta de una bola de fuego que trata de predecir la ubicacion que tendrá el jugador para interceptarlo. En el momento que se decide a lanzar, fija un punto y ataca. Se fija en un punto porque ahi el jugador si tiene reflejos puede esquivarlo.  

<img width="84" height="36" alt="bolalanzada" src="https://github.com/user-attachments/assets/ffb2aa1f-ecfd-4f2a-aa1a-746a593ebda2" />


* En el momento que tiene 3 vidas o menos, se activa un efecto que busca poner nervioso al jugador, remarcando que está cerca de morir

<img width="1000" height="600" alt="rayos" src="https://github.com/user-attachments/assets/14afebb2-fd42-471e-98cf-e1388c845753" />


* Al quedarse sin vidas, podrá escribir su nombre como los juegos antiguos donde colocaba 3 letras.

<img width="1243" height="737" alt="image" src="https://github.com/user-attachments/assets/9dc3b067-293e-4034-96d7-c13d1fbc76ec" />


* Estas entran al ranking de los 5 mejores puntajes, si es que superó alguna marca.

<img width="1244" height="742" alt="image" src="https://github.com/user-attachments/assets/1cb83b9f-5175-40ae-8fd7-afc62bd08bbd" />


## Funcionamiento
Su funcionamiento se divide en 2 partes:
* Arduino: que se encarga de la parte de cálculo, dependiendo de las mediciones que le lleguen de los botones y el joystick físico.
* Processing: toma los datos enviados de Arduino y dibuja todos los aspectos del juego.

También está dividido por modos o estados, donde, dependiendo en que modo se encuentra, los botones funcionan de forma específica.

## Conexión física
Joystick: 
* VCC a 5V
* GND a GND
* VRX a A0
* VRY a A1

Botones:
Conexión pull-up
* Boton de seleccion a PIN 2
* Boton de dash a PIN 3

Leds:
Todos con una resistencia de 220 ohms 
* Led 1 a PIN 4
* Led 2 a PIN 5
* Led 3 a PIN 6
* Led 4 a PIN 7

<img width="901" height="678" alt="image" src="https://github.com/user-attachments/assets/bd46392f-32c4-4b3a-a9d1-a9d15fe3c270" />
