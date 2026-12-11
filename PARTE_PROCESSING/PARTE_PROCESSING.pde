import processing.serial.Serial;
import java.io.*; // para escribir y leer el archivo binario del ranking

// =============================================================== VARIABLES ======================================================================================
PImage personaje, rayos, enrique, donpollo, cuchillo, hueso; // Declaracion de tipo imagen

// =============== DATOS QUE LLEGAN DE ARDUINO ===============
// (Arduino calcula posición, dirección, dash y selección del menú. Acá solo se guardan para dibujar)
boolean caminando = false;        // si el jugador se está moviendo (para la animación)
int dashCarga = 1000;             // ms desde el último dash (0 a esperaDash)
boolean dashPendiente = false;    // true cuando llegó un dash nuevo y falta iniciar la estela
boolean eventoSeleccion = false;  // true cuando se apretó el botón de selección
int puntos = 0;                   // segundos sobrevividos (1 segundo = 1 punto). Los cuenta Arduino

// Dash (solo para dibujar)
int esperaDash = 1000; // tiene que coincidir con ESPERA_DASH de Arduino

// Estela que deja el dash
float anteriorX, anteriorY;
int anteriorDireccion = 1; // hacia dónde miraba el gato cuando hizo el dash
int transparencia = 0;

// Dibujo de corazon de vida // 0 no dibuja, 1 es rojo
int[][] figura = {
  {0, 1, 0, 1, 0},
  {1, 1, 1, 1, 1},
  {1, 1, 1, 1, 1},
  {0, 1, 1, 1, 0},
  {0, 0, 1, 0, 0}
};
int posX = 5; // pocision inicial en x
int posY = 5; // posicion inicial en y
int tam = 4; // tamaño de corazon

// posicion de dibujo del cuadrado blanco
int limiteX = 350;
int limiteY = 150;
int tamCaja = 300; // lado del cuadrado blanco

// =================== ATAQUES ======================
int cantidadAtaques = 3; // cuántos tipos de ataque hay 
int ataqueActual = -1; // -1 = descanso, 0 = huesos, 1 = cruz, 2 = cuchillos
int contador = 0; // frames que lleva el ataque actual 
int pausaAtaques = 25; // frames de descanso entre un ataque y el siguiente

// Daño y recuperación
float radioHitbox = 12; // la caja de colisión del jugador es un cuadrado de 24x24
int invulnerableHasta = 0; 
int tiempoRecuperacion = 1500; // ms sin poder perder vida después de un golpe

// ----- ATAQUE 0: HUESOS -----
int numHuesos = 12; // columnas de huesos
int anchoColumna = 25; // ancho por hueso
float huecoHueso = 130; // alto del pasillo libre
float amplitudHueso = 60; // cuánto sube y baja el pasillo
float velocidadOnda = 0.05; // qué tan rápido serpentea (radianes por frame)
float desfaseOnda = 0.5; // diferencia de la onda entre una columna y la siguiente
int avisoHuesos = 45; // frames de aviso 
int duracionHuesos = 150; // frames peligrosos
int ajusteHueso = 6; // hitbox
int anchoHueso = 27, largoHueso = 180;  // tamaño del png
float anguloHuesos = 0; // 0 = normal, 90° = rotado (se sortea en cada ataque)

// ----- ATAQUE 1: CRUZ -----
float cruzX, cruzY; // centro de la cruz
int tiempoSeguimiento = 30; // frames en que la cruz sigue al jugador 
int tiempoBloqueo = 35; // frames con la cruz fija
int tiempoDisparo = 20; // frames en que los rayos hacen daño
int anchoCruz = 120; // grosor de los rayos de la cruz (+)
int anchoCruzX = 90; // grosor de los rayos de la X
int anchoActual = 120; // grosor del modo que salió en este ataque
float anguloCruz = 0; // 0 = cruz (+), 45° = X (se sortea en cada ataque)
int largoRayo = 1200; // mitad del largo de los rayos: alcanza para cubrir toda la pantalla

// ----- ATAQUE 2: CUCHILLOS -----
int olas = 3; // cuántas olas tiene el ataque
int ola = 0; // ola actual
int ladoOla = 0;  // de dónde vienen: 0 = arriba, 1 = derecha, 2 = abajo, 3 = izquierda
int casillas = 9; // casillas en total, 7 con cuchillos y 2 libres
int[] patron = new int[casillas]; // lugar para la cantidad de casillas
int esperaCuchillos = 35; // frames de aviso
int velCuchillos = 10; // píxeles por frame al moverse
float hitAnchoCuch = 20, hitLargoCuch = 80; // HITBOX
int largoCuchillo = 84; // tamaño del png // sirve para medir la distancia de separacion al cuadro blanco cuando aparecen los cuchillos

// =================== INTRO ======================
boolean enIntro = true;   // true = se está mostrando la presentación
boolean saliendo = false; // true = terminó el último diálogo y la pantalla se oscurece
int lineaActual = 0;      // variable de control para el diálogo que se muestra
int inicioIntro, inicioLinea, inicioSalida; // millis() en que empezó cada etapa

String[] nombres = {"Don Pollo", "Enrique"}; // 0 = Don Pollo, 1 = Enrique
int[] quienHabla = {1, 0, 1, 0, 1, 0}; // hablan 1 vez cada uno

String[] dialogos = {
  "¡Bienvenido a los Juegos de la Muerte!",
  "Aquí solo sobrevive el que sabe esquivar.",
  "Los juegos no acaban hasta que alguien muera.",
  "Cada golpe te quita una vida. Tienes diez.",
  "Muévete con el joystick y haz dash con el botón.",
  "Que comiencen los juegos... buena suerte."
};

float msPorLetra = 45;   // velocidad de escritura (más chico = más rápido)
int pausaDialogo = 1500; // espera después de escribir cada línea (ms)
int duracionTransicion = 500;  // duración del fundido de entrada y de salida (ms)

// Posición de los personajes en la intro
int polloX = 100;
int ranaX = 450;
int personajesY = 40;

// =============== MENÚ DE SELECCIÓN DE PERSONAJE ==================
boolean enMenu = false;            // true mientras se muestra el menú
PImage[] opciones = new PImage[4]; // imágenes de los personajes elegibles
String[] archivosPersonajes = {"gatito.png", "amongus.png", "patito.png", "homero.png"}; 
String[] nombresPersonajes = {"Gatito", "Among Us", "Patito", "Homero"};

int seleccion = 0;        // personaje elegido (0 a 3). Lo calcula Arduino
float separacion = 240;   // distancia horizontal entre un personaje y el siguiente

// =============== PAUSA ==================
boolean pausado = false;   // true mientras el juego está en pausa
PImage fondoPausa;         // captura del juego al pausar
int inicioPausa = 0;       // millis() en que se pausó
int ultimoCambioPausa = 0; // para no pausar y despausar dos veces con un solo toque

// =============== PANTALLA DE DERROTA ==================
boolean enFin = false;     // true cuando la vida llegó a 0: el juego queda congelado
PImage fondoFin;           // captura del último frame del juego
int inicioFin = 0;         // millis() en que se perdió (para no aceptar el botón enseguida)
int esperaBotonFin = 600;  // ms en los que se ignora el botón apenas se pierde
int opcionFin = 0;         // 0 = REINICIAR, 1 = MENÚ DE PERSONAJES. Lo calcula Arduino

// Ingreso de nombre (antes del ranking)
boolean enNombre = false;  // true mientras se escribe el nombre de 3 letras
String nombre = "AAA";     // nombre que se está escribiendo. Lo calcula Arduino
int posicionNombre = 0;    // letra que se está editando (0 a 2). Lo calcula Arduino
String nombreFinal = "";   // nombre confirmado, el que entra al ranking

// =============== RANKING (LISTA ENLAZADA + ARCHIVO BINARIO) ==================
class NodoRanking // cada nodo guarda un nombre, un puntaje y apunta al siguiente
{
  String nombre;
  int puntos;
  NodoRanking siguiente;

  NodoRanking(String n, int p)
  {
    nombre = n;
    puntos = p;
    siguiente = null;
  }
}

NodoRanking ranking = null;      // primer nodo de la lista (el mejor puntaje)
int totalRanking = 0;            // cantidad de nodos en la lista
int maxRanking = 5;              // se guardan los 5 mejores
String archivoRanking = "ranking_nombres.bin";
int posicionNueva = 0;           // lugar que ocupó la partida recién terminada (0 = no entró)
int puntosFinal = 0;             // puntos de la partida que se perdió
int centroFinX = 320;            // centro de la parte izquierda de la pantalla de derrota

// =============== COMUNICACION ARDUINO =================
Serial puerto;

// ==================================== CLASE PERSONAJE =============================================
// Arduino manda la posición y hacia dónde mira. Acá solo se guarda, se anima y se dibuja
class Jugador 
{
  int vida = 10;
  float x = 500; // posicion (la actualiza Arduino)
  float y = 300; // posicion (la actualiza Arduino)
  int direccionMirada = 1; // 1 para un lado, -1 para voltear la imagen (la actualiza Arduino)

  // Animación de caminata
  float animFase = 0;       // acumula el "tiempo" de la caminata // se usa como angulo en el seno
  float animIntensidad = 0; // 0 = quieto, 1 = caminando a pleno

  // -------- FUNCION ANIMAR PERSONAJE --------
  void animar(boolean caminando) 
  {
    float objetivo; // quiere llegar a 1 cuando camina o quiere llegar a 0 cuando no camina
    if (caminando)
    {
      objetivo = 1;
    }
    else
    {
      objetivo = 0;
    }
    animIntensidad = lerp(animIntensidad, objetivo, 0.15); // cambia suave entre caminando y no caminando

    // La fase avanza solo si se mueve
    if (caminando) 
    {
      animFase = animFase + 0.25; // sube indefinidamente, permite generar el movimiento con sin()
    }
  }

  // -------- FUNCION MOSTRAR PERSONAJE ----------------
  void mostrar() 
  {
    // Cálculo de los efectos
    float rebote   = abs(sin(animFase)) * 6 * animIntensidad; // pixeles que salta el personaje
    float balanceo = sin(animFase) * 0.12 * animIntensidad; // cuanto se inclina para los lados

    pushMatrix(); // para solo modificar el personaje
      translate(x, y - rebote); 
      rotate(balanceo); 
      scale(direccionMirada, 1); // lo gira dependiendo donde mira
      imageMode(CENTER); 
      image(personaje, 0, 0, 60, 60); 
      imageMode(CORNER); 
    popMatrix();
  }
}
Jugador jugador;

// =============================================================== SETUP ======================================================================================
void setup() 
{
  size(1000, 600); // tamaño pantalla

  // Personajes del menú de selección
  for (int i = 0; i < opciones.length; i++) 
  {
    opciones[i] = loadImage(archivosPersonajes[i]); // carga los personajes
  }
  personaje = opciones[0];
  rayos = loadImage("rayos.png");
  enrique = loadImage("prueba.png");
  donpollo = loadImage("donpollo.png");
  cuchillo = loadImage("cuchillo.png");
  hueso = loadImage("hueso.png");
  rayos.resize(1000, 600);

  jugador = new Jugador(); // se crea ANTES de abrir el puerto, porque serialEvent() lo usa

  cargarRanking(); // lee el archivo binario y arma la lista

  // Arranca la presentación // se reproduce en draw() solo una vez
  inicioIntro = millis();
  inicioLinea = millis();

  // -------- COMUNICACION SERIAL -------
  println(Serial.list()); // muestra los puertos disponibles
  puerto = new Serial(this, Serial.list()[1], 115200); // SELECCIONAR EL PUERTO CORRECTO (115200 igual que en Arduino)
  puerto.bufferUntil('\n');
}

// =================================================================== DRAW ==================================================================================
void draw() 
{
  actualizarBotonSeleccion();

  // -------- INTRO --------
  if (enIntro) 
  {
    dibujarIntro();
    return;
  }

  // -------- MENÚ ---------
  if (enMenu) 
  {
    dibujarMenu();
    return;
  }

  // -------- INGRESO DE NOMBRE (el juego queda congelado) ---------
  if (enNombre)
  {
    dibujarPantallaNombre();
    return;
  }

  // -------- DERROTA: ranking y opciones (el juego queda congelado) ---------
  if (enFin)
  {
    dibujarPantallaFin();
    return;
  }

  // -------- PAUSA (el juego queda congelado) ---------
  if (pausado)
  {
    dibujarPausa();
    return;
  }

  // -------- JUEGO --------
  background(0);

  dibujarRayos(); 
  dibujarCorazones();
  dibujarEstelaDash();
  actualizarAtaques(); // elige, dibuja y revisa los golpes del ataque actual

  // ---- DIBUJAR AL PERSONAJE CON ANIMACIONES ----
  jugador.animar(caminando); // caminando viene de Arduino
  if (millis() < invulnerableHasta && (frameCount / 5) % 2 == 0) tint(255, 70); // parpadea mientras se recupera de un golpe
  jugador.mostrar();
  noTint();

  dibujarCuadroBlanco();
  dibujarBarraDash();
  dibujarContador(); // va AL FINAL para que ningún efecto lo tape

  // ---- SI SE QUEDÓ SIN VIDAS: se saca una captura del frame y se congela todo ----
  if (jugador.vida <= 0)
  {
    puntosFinal = puntos;   // puntos de esta partida (todavía no entra al ranking: falta el nombre)

    fondoFin = get();       // guarda el último frame tal cual se ve
    enNombre = true;        // primero se pide el nombre
    inicioFin = millis();
    puerto.write('N');      // Arduino deja de mover al jugador y pasa a editar el nombre
  }
}

// =================================================================== FUNCIONES ==================================================================================

// ============ CINEMÁTICA DE PRESENTACIÓN ================
void dibujarIntro() 
{
  int ahora = millis(); // tiempo para usar en los calculos de tiempo

  String texto = dialogos[lineaActual]; // guarda a donde está ubicado

  if (!saliendo && ahora - inicioLinea > texto.length() * msPorLetra + pausaDialogo) // mientras no sea saliendo de la presentacion y pasó mas tiempo para cada frase, pasa a la siguiente
  {
    if (lineaActual < dialogos.length - 1) // se fija si hay otro dialogo
    {
      lineaActual++;
      inicioLinea = ahora;
    } else {
      saliendo = true;
      inicioSalida = ahora;
    }
  }

  texto = dialogos[lineaActual];
  int hablando = quienHabla[lineaActual]; // 0 habla don pollo y 1 habla enrique
  boolean hablaPollo = (hablando == 0); // condicion para que sea true

  // --- efecto máquina de escribir ---
  int letras = constrain(int((ahora - inicioLinea) / msPorLetra), 0, texto.length()); //cantidad de letras que va aumentando
  boolean escribiendo = (letras < texto.length()); // condicion para que sea true

  // --- Saltito del personaje al hablar ---
  int saltito = 0;
  if (escribiendo) 
  {
    saltito = int(abs(sin(ahora * 0.02)) * 4); // 4 es la amplitud máxima // 0.02 la velocidad
  }

  pushStyle(); // guarda la configuracion de colores

  background(0);

  // --- PERSONAJES EN INTRO ---
  if (hablaPollo) 
  {
    tint(255);
    image(donpollo, polloX, personajesY - saltito);
    tint(90);
    image(enrique, ranaX, personajesY);
  }
  else
  {
    tint(90);
    image(donpollo, polloX, personajesY);
    tint(255);
    image(enrique, ranaX, personajesY - saltito);
  }
  noTint();

  // --- DIBUJA SUBTÍTULOS ---
  textAlign(CENTER, CENTER); // da la colocacion centrada
  textSize(22); // tamaño de los nombres
  if (hablaPollo) 
  {
    fill(255, 200, 0); // color amarillo
  } 
  else 
  {
    fill(140, 220, 60); // color verde
  }
  text(nombres[hablando], width / 2, 470);

  textAlign(LEFT, CENTER); // de izquierda a derecha
  textSize(28);
  fill(255);
  float xTexto = ((width/2) - (textWidth(texto) / 2)); // posicion para que quede centrada
  text(texto.substring(0, letras), xTexto, 520); // le va pasando de a poco las letras

  // --- SKIP DE INTRO ---
  textAlign(RIGHT, BOTTOM);
  textSize(16);
  fill(150); // gris, para que no distraiga
  text("SKIP <BOTÓN>", width - 20, height - 15);

  // --- TRANSICION ---
  float transicion = 0;
  if (ahora - inicioIntro < duracionTransicion) // transicion cuando arranca el programa
  {
    transicion = map(ahora - inicioIntro, 0, duracionTransicion, 255, 0); // valor para la opacidad del cuadro negro
  }
  if (saliendo) // transicion cuando termina la intro
  {
    transicion = constrain(map(ahora - inicioSalida, 0, duracionTransicion, 0, 255), 0, 255); // valor para la opacidad del cuadro negro
  }
  noStroke();
  fill(0, transicion); // fill(negro, transparencia)
  rect(0, 0, width, height); // cuadro negro que ocupa toda la pantalla

  popStyle(); // restaura la configuracion de colores

  // saca la intro y mete el menú
  if (saliendo && ahora - inicioSalida >= duracionTransicion) 
  {
    enIntro = false;
    enMenu = true; // sigue el menú de selección de personaje
    puerto.write('M'); // Arduino pasa a mover la selección con el joystick
  }
}

// ================= MENÚ DE SELECCIÓN DE PERSONAJE =================
void dibujarMenu() 
{
  int n = opciones.length;
  pushStyle(); 
  background(0);

  // --- Título ---
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(52);
  text("Selecciona tu personaje", width / 2, 70);

  // --- Los vecinos ---
  int anterior = seleccion - 1;
  if (anterior < 0)          // si se pasó por abajo del primero
  {
    anterior = n - 1;        // vuelve al último
  }
  int siguiente = seleccion + 1;
  if (siguiente >= n)        // si se pasó por arriba del último
  {
    siguiente = 0;           // vuelve al primero
  }

  // pasa los datos necesarios a la funcion dibujarPersonaje
  dibujarPersonaje(opciones[anterior], width / 2 - separacion, 210, 100); // izquierda, chico y apagado
  dibujarPersonaje(opciones[siguiente], width / 2 + separacion, 210, 100); // derecha, chico y apagado
  dibujarPersonaje(opciones[seleccion], width / 2, 330, 255);             // centro, grande y completo

  // Nombre del personaje que está al centro
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(30);
  text(nombresPersonajes[seleccion], width / 2, 440);

  // Ayuda en el menú
  fill(200);
  textSize(16);
  text("Joystick izquierda / derecha: elegir          BOTÓN: jugar", width / 2, 540);
  popStyle();
}

// ------ DIBUJAR PERSONAJES EN MENU -------
void dibujarPersonaje(PImage img, float x, float tam, float opacidad) 
{
  tint(255, opacidad); 
  imageMode(CENTER);
  image(img, x, 290, tam, tam);
  imageMode(CORNER);
  noTint();
}

// ----- COMIENZA EL JUEGO -------
void comenzarJuego() 
{
  personaje = opciones[seleccion];
  enMenu = false;
  enFin = false;
  enNombre = false;
  pausado = false;
  resetearJuego(); // deja todo como al principio
  puerto.write('G'); // Arduino empieza a calcular el movimiento del juego
}

// ----- DEJA EL JUEGO DESDE 0 -------
void resetearJuego()
{
  jugador.vida = 10;
  jugador.x = 500; // misma posición inicial que usa Arduino
  jugador.y = 300;
  jugador.direccionMirada = 1;
  jugador.animFase = 0;
  jugador.animIntensidad = 0;

  puntos = 0;
  posicionNueva = 0;

  caminando = false;
  dashPendiente = false;
  transparencia = 0;
  dashCarga = esperaDash;

  ataqueActual = -1; // descanso: el primer ataque arranca después de la pausa
  contador = 0;
  invulnerableHasta = 0;
}

// ================= PANTALLA DE DERROTA =================
void dibujarPantallaFin()
{
  image(fondoFin, 0, 0); // el juego congelado como quedó

  pushStyle();
  noStroke();
  fill(0, 170); // oscurece un poco el fondo
  rect(0, 0, width, height);

  textAlign(CENTER, CENTER);

  // --- parte izquierda: mensaje, puntos y opciones ---
  fill(255);
  textSize(38);
  text(nombreFinal + ": " + puntosFinal + " puntos", centroFinX, 190);

  dibujarOpcionFin("REINICIAR", 320, opcionFin == 0);
  dibujarOpcionFin("MENÚ DE PERSONAJES", 385, opcionFin == 1);

  fill(150);
  textSize(16);
  text("Joystick arriba / abajo: elegir          BOTÓN: aceptar", centroFinX, 540);

  // --- parte derecha: ranking ---
  stroke(100);
  line(640, 110, 640, 500); // separador
  noStroke();
  dibujarRanking();
  popStyle();
}

// ------ DIBUJA EL RANKING (recorre la lista enlazada) ------
void dibujarRanking()
{
  textAlign(CENTER, CENTER);
  fill(255);
  textSize(32);
  text("MEJORES PUNTAJES", 810, 150);

  textAlign(LEFT, CENTER);
  textSize(28);

  NodoRanking actual = ranking;
  int posicion = 1;

  while (actual != null)
  {
    if (posicion == posicionNueva)
    {
      fill(255, 200, 0); // el puntaje de esta partida se resalta en amarillo
    }
    else
    {
      fill(255);
    }
    float yFila = 220 + (posicion - 1) * 50;
    text(posicion + ")", 675, yFila);
    text(actual.nombre, 730, yFila);
    text(actual.puntos + " puntos", 820, yFila);

    actual = actual.siguiente;
    posicion++;
  }
}

// ------ DIBUJA UNA OPCION: la seleccionada con más intensidad ------
void dibujarOpcionFin(String texto, float y, boolean seleccionada)
{
  textSize(32);
  if (seleccionada)
  {
    fill(255);       // intenso
  }
  else
  {
    fill(255, 90);   // apagado
  }
  text(texto, centroFinX, y);
}

// ------ ACEPTAR OPCION DE LA PANTALLA DE DERROTA ------
void aceptarOpcionFin()
{
  if (opcionFin == 0)
  {
    comenzarJuego(); // REINICIAR: mismo personaje, desde 0
  }
  else
  {
    enFin = false;   // MENÚ DE PERSONAJES
    enMenu = true;
    puerto.write('M');
  }
}

// ================= FUNCIONES DENTRO DEL JUEGO =================

// ------- RAYOS  ---------
void dibujarRayos() 
{
  if (jugador.vida <= 3) 
  {
    float opacidadRayos = map(sin(frameCount * 0.20), -1, 1, 100, 255); // oscila entre 100 y 255 de opacidad
    tint(255, opacidadRayos); 
      image(rayos, 1, 1);
    noTint();
  }
}

// --- CORAZONES CON EFECTO DE LATIDO ---
void dibujarCorazones() 
{
  fill(255, 0, 0); // color rojo
  stroke(255, 0, 0); // bordes rojos

  for (int i = 0; i < jugador.vida; i++) 
  {
    float velocidadLatido = 0.025 * (11 - jugador.vida); // mientras menos vida, mas rapido
    float latido = sin(frameCount * velocidadLatido) * 0.2; // usa velocidadLatido como angulo
    float escalaActual = 1.0 + latido; // escala variable de los corazones

    // dibujo de cada corazon
    for (int fila = 0; fila < figura.length; fila++) 
    {
      for (int columna = 0; columna < figura[fila].length; columna++) 
      {
        if (figura[fila][columna] == 1) 
        {
          float tamDinamico = tam * escalaActual; // modifica tamaño constantemente
          float xCorazon = posX * 5 * i + (columna * (tam * escalaActual)); // separa cada 25 pixeles y le da la posicion a cada cuadradito en columna
          float yCorazon = posY + (fila * (tam * escalaActual)); // la posicion en y no varía con i

          rect(xCorazon, yCorazon, tamDinamico, tamDinamico); // dibuja cada pixel del corazon
        }
      }
    }
  }
}

// ----- DIBUJAR ESTELA DEL DASH -----
void dibujarEstelaDash() 
{
  // Arduino avisó que se hizo un dash: arranca la estela
  if (dashPendiente)
  {
    transparencia = 150;
    dashPendiente = false;
  }

  if (transparencia > 0) 
  {
    pushMatrix(); // solo modifica la estela hasta popMatrix()
      translate(anteriorX, anteriorY); // posicion donde estaba antes del dash (la manda Arduino)
      scale(anteriorDireccion, 1); // lo escala dependiendo la direccion que tenia
        tint(255, transparencia); // se desvanece de a poco
          imageMode(CENTER);
          image(personaje, 0, 0, 60, 60); // imprime la estela
          imageMode(CORNER);
        noTint();
    popMatrix();

    transparencia = transparencia - 3;
  }
}

// ======================= ATAQUES ==========================
// ----------- EJECUTA EL ATAQUE QUE HAY ------------
void actualizarAtaques() 
{
  contador++;

  if (ataqueActual == -1) // descanso entre ataques
  {
    if (contador >= pausaAtaques) iniciarAtaque(); // espera los 25 frames entre ataques
    return;
  }

  if (ataqueActual == 0) actualizarHuesos();
  else if (ataqueActual == 1) actualizarCruz();
  else if (ataqueActual == 2) actualizarCuchillos();
}

// ------ ELIGE ATAQUE ----------
void iniciarAtaque() 
{
  int nuevo = int(random(cantidadAtaques)); // sortea un tipo de ataque
  ataqueActual = nuevo;
  contador = 0;

  // cada ataque prepara lo suyo antes de empezar
  if (nuevo == 0) iniciarHuesos();
  if (nuevo == 1) iniciarCruz();
  if (nuevo == 2) iniciarCuchillos();
}

// ------ TERMINAR ATAQUE ------
void terminarAtaque() 
{
  ataqueActual = -1; // vuelve al descanso
  contador = 0;
}

// ------- VER SI HAY COLISION CON UN RECTÁNGULO -------
// Devuelve true si la caja del jugador toca el rectángulo.
// rx, ry = esquina de arriba a la izquierda del rectángulo
// rw, rh = ancho y alto del rectángulo
boolean colisionRect(float rx, float ry, float rw, float rh)
{
  // --- Bordes de la hitbox del jugador ---
  float jugadorIzq    = jugador.x - radioHitbox;
  float jugadorDer    = jugador.x + radioHitbox;
  float jugadorArriba = jugador.y - radioHitbox;
  float jugadorAbajo  = jugador.y + radioHitbox;

  // --- Bordes del ataque ---
  float rectIzq    = rx;
  float rectDer    = rx + rw;
  float rectArriba = ry;
  float rectAbajo  = ry + rh;

  // --- Casos donde no se tocan ---
  if (jugadorDer <= rectIzq)      return false; // todo a la izquierda del rectángulo
  if (jugadorIzq >= rectDer)      return false; // todo a la derecha
  if (jugadorAbajo <= rectArriba) return false; // todo arriba
  if (jugadorArriba >= rectAbajo) return false; // todo abajo

  // --- si no se cumple ninguna, se tocan ---
  return true;
}

// ------- Colision Franja -------
boolean colisionFranja(float px, float py, float angulo, float ancho)
{
  float dx = jugador.x - px; // desde el centro del rayo hasta el jugador
  float dy = jugador.y - py;

  // (nx, ny) apunta hacia el costado del rayo (perpendicular a su dirección)
  float nx = -sin(angulo);
  float ny = cos(angulo);

  // qué tan lejos del eje del rayo está el centro del jugador
  float distancia = abs(dx * nx + dy * ny);

  // hasta dónde llega el golpe
  float alcance = ancho / 2 + radioHitbox * (abs(nx) + abs(ny));

  return distancia < alcance;
}

// -------- PERDER VIDA Y AVISAR A ARDUINO --------
void reducirVida()
{
  if (millis() > invulnerableHasta)
  {
    jugador.vida = jugador.vida - 1;

    // Avisar a Arduino que se perdio una vida
    puerto.write("L\n");
    invulnerableHasta = millis() + tiempoRecuperacion;
  }
}

// ----- ATAQUE 0: HUESOS -----
// --- inicializa huesos ---
void iniciarHuesos() 
{
  if (random(1) < 0.5) anguloHuesos = 0;
  else anguloHuesos = radians(90);
}

// ---- Colision Huesos ----
boolean colisionHueso(float rx, float ry, float rw, float rh) 
{
  if (anguloHuesos == 0) return colisionRect(rx, ry, rw, rh); // normal

  float cx = limiteX + tamCaja / 2; // centro de la caja
  float cy = limiteY + tamCaja / 2;
  float nuevoX = cx - (ry - cy) - rh;
  float nuevoY = cy + (rx - cx);
  return colisionRect(nuevoX, nuevoY, rh, rw);
}

// --------- Actualizar Huesos ----------
void actualizarHuesos() 
{
  boolean peligroso = (contador > avisoHuesos); // en el aviso se ven transparentes y no hacen daño
  float fase = contador * velocidadOnda; // el tiempo hace avanzar la onda

  if (peligroso) tint(255); else tint(90);

  clip(limiteX, limiteY, tamCaja, tamCaja); // para que los huesos solo se vean dentro de la caja

  // rotate dibuja todo igual, pero rotado
  pushMatrix();
    translate(limiteX + tamCaja / 2, limiteY + tamCaja / 2); // el origen pasa al centro de la caja
    rotate(anguloHuesos); // 0 = normal, 90° = rotado
    translate(-(limiteX + tamCaja / 2), -(limiteY + tamCaja / 2)); // se devuelve el origen

    for (int i = 0; i < numHuesos; i++) 
    {
      int x = limiteX + i * anchoColumna + 5;
      float centro = limiteY + tamCaja / 2 + amplitudHueso * sin(fase + i * desfaseOnda); // centro del pasillo en esta columna
      int techo = int(centro - huecoHueso / 2); // donde termina el hueso de arriba
      int piso = int(centro + huecoHueso / 2); // donde empieza el hueso de abajo

      image(hueso, x, techo - largoHueso); // hueso de arriba
      image(hueso, x, piso); // hueso de abajo

      if (peligroso) 
      {
        if (colisionHueso(x + ajusteHueso, techo - largoHueso, anchoHueso - 2 * ajusteHueso, largoHueso))
        {
          reducirVida(); 
        }
        if (colisionHueso(x + ajusteHueso, piso, anchoHueso - 2 * ajusteHueso, largoHueso)) 
        {
          reducirVida();
        }
      }
    }
  popMatrix();
  noClip();
  noTint();

  if (contador > avisoHuesos + duracionHuesos) terminarAtaque(); // termina el ataque
}

// ----- ATAQUE 1: CRUZ (+) o (x) -----
// --- inicializa el modo ---
void iniciarCruz() 
{
  if (random(1) < 0.5) 
  {
    anguloCruz = 0; // +
    anchoActual = anchoCruz;
  } 
  else 
  {
    anguloCruz = radians(45); // x
    anchoActual = anchoCruzX;
  }
}

// ------ Actualizar Cruz --------
void actualizarCruz() 
{
  if (contador < tiempoSeguimiento) // la cruz sigue al jugador
  {
    cruzX = jugador.x;
    cruzY = jugador.y;
  }

  boolean disparando = (contador >= tiempoSeguimiento + tiempoBloqueo); // antes de eso es solo aviso

  noStroke();

  pushMatrix();
    translate(cruzX, cruzY); // el origen pasa al centro de la cruz
    rotate(anguloCruz); // 0 = cruz (+), 45° = X

    if (!disparando) // queda quieta
    {
      if (contador < tiempoSeguimiento) fill(120); else fill(255, 0, 0); // líneas finas grises mientras sigue al jugador, rojas cuando ya quedó fija
      rect(-2, -largoRayo, 4, largoRayo * 2); // línea vertical
      rect(-largoRayo, -2, largoRayo * 2, 4); // línea horizontal
    } 
    else // dispara
    {
      fill(255);
      rect(-anchoActual / 2, -largoRayo, anchoActual, largoRayo * 2); // rayo vertical
      rect(-largoRayo, -anchoActual / 2, largoRayo * 2, anchoActual); // rayo horizontal
    }
  popMatrix();

  if (disparando) 
  {
    // los dos rayos: uno con el ángulo de la cruz y el otro girado 90°
    if (colisionFranja(cruzX, cruzY, anguloCruz, anchoActual)) reducirVida();
    if (colisionFranja(cruzX, cruzY, anguloCruz + radians(90), anchoActual)) reducirVida();
  }

  if (contador >= tiempoSeguimiento + tiempoBloqueo + tiempoDisparo) terminarAtaque(); // termina el ataque
}

// ----- ATAQUE 2: CUCHILLOS -----
// --- inicializa ----
void iniciarCuchillos() 
{
  ola = 0;
  nuevaOla();
}

// --- elige un lado y arma el patrón de cuchillos ---
void nuevaOla() 
{
  ladoOla = int(random(4));

  for (int i = 0; i < casillas; i++) 
  {
    patron[i] = 1; // todas con cuchillo
  }
  int hueco = int(random(casillas - 1)); // dos casillas libres juntas
  patron[hueco] = 0;
  patron[hueco + 1] = 0;

  contador = 0; // la ola empieza
}

// --- dibujar los cuchillos ---
void actualizarCuchillos() 
{
  boolean cayendo = (contador > esperaCuchillos); // aviso
  int avance = 0; // cuánto recorrieron desde su lugar de salida
  if (cayendo) avance = (contador - esperaCuchillos) * velCuchillos; // aumenta cada 10 pixeles por frame

  int tamCasilla = tamCaja / casillas;
  int mitad = largoCuchillo / 2 + 10; // sale justo afuera de la caja

  if (cayendo) tint(255); else tint(110); 

  for (int i = 0; i < casillas; i++) 
  {
    if (patron[i] == 1) 
    {
      int p = i * tamCasilla + tamCasilla / 2; // centro de la casilla a lo largo del lado
      float kx = 0;
      float ky = 0;
      float angulo = 0; // el png apunta hacia abajo; se gira según el lado

      if (ladoOla == 0) // arriba: cae
      {
        kx = limiteX + p;
        ky = limiteY - mitad + avance;
        angulo = 0;
      }
      else if (ladoOla == 1) // derecha: va hacia la izquierda
      {
        kx = limiteX + tamCaja + mitad - avance;
        ky = limiteY + p;
        angulo = radians(90); 
      }
      else if (ladoOla == 2) // abajo: sube
      {
        kx = limiteX + p;
        ky = limiteY + tamCaja + mitad - avance;
        angulo = radians(180); 
      }
      else // izquierda: va hacia la derecha
      {
        kx = limiteX - mitad + avance;
        ky = limiteY + p;
        angulo = radians(270); 
      }

      pushMatrix();
        translate(kx, ky);
        rotate(angulo);
        imageMode(CENTER);
        image(cuchillo, 0, 0);
        imageMode(CORNER);
      popMatrix();

      if (cayendo) 
      {
        if (ladoOla == 0 || ladoOla == 2) // cuchillo vertical: alto = largo
        {
          if (colisionRect(kx - hitAnchoCuch / 2, ky - hitLargoCuch / 2, hitAnchoCuch, hitLargoCuch)) reducirVida();
        }
        else                              // cuchillo horizontal: se intercambian ancho y largo
        {
          if (colisionRect(kx - hitLargoCuch / 2, ky - hitAnchoCuch / 2, hitLargoCuch, hitAnchoCuch)) reducirVida();
        }
      }
    }
  }
  noTint();

  if (avance > tamCaja + 2 * mitad)  // ya atravesaron toda la caja
  {
    ola++;
    if (ola >= olas) terminarAtaque(); // termina ataque
    else nuevaOla(); // sino nueva oleada
  }
}

// -------- CUADRADO BLANCO --------
void dibujarCuadroBlanco() 
{
  noFill(); // sin pintar el interior
  stroke(255); // bordes blancos
  rect(limiteX, limiteY, tamCaja, tamCaja); 
}

// -------- BARRA DE DASH (solo aparece mientras se carga) --------
void dibujarBarraDash() 
{
  if (dashCarga < esperaDash) // dashCarga viene de Arduino
  {
    float anchoBarra = map(dashCarga, 0, esperaDash, 150, 0); // se achica de 150 a 0 píxeles
    stroke(0);
    fill(26, 82, 140); // color azulado
    rect(425, 465, anchoBarra, 5);
  }
}

// ============== RECIBIR DATOS DE ARDUINO ==============
// Formato: x,y,direccion,caminando,dashEvento,dashCarga,anteriorX,anteriorY,anteriorDireccion,seleccion,seleccionEvento,opcionFin,puntos,nombre,posicionNombre
void serialEvent(Serial p)
{
  String mensaje = p.readStringUntil('\n');

  if (mensaje == null) return;

  mensaje = trim(mensaje);
  String[] datos = split(mensaje, ',');

  if (datos.length != 15) return; // paquete incompleto: se ignora

  jugador.x = int(datos[0]);
  jugador.y = int(datos[1]);
  jugador.direccionMirada = int(datos[2]);
  caminando = (int(datos[3]) == 1);

  if (int(datos[4]) == 1) dashPendiente = true; // evento: se hizo un dash
  dashCarga = int(datos[5]);
  anteriorX = int(datos[6]);
  anteriorY = int(datos[7]);
  anteriorDireccion = int(datos[8]);

  seleccion = int(datos[9]);
  if (int(datos[10]) == 1) eventoSeleccion = true; // evento: se apretó el botón

  opcionFin = int(datos[11]); // opción marcada en la pantalla de derrota
  puntos = int(datos[12]);    // segundos sobrevividos
  nombre = datos[13];         // nombre de 3 letras que se está escribiendo
  posicionNombre = int(datos[14]);
}

// ============ BOTON DE SELECCION ============
// Arduino avisa cuando se apretó; acá se decide qué hace según la pantalla
void actualizarBotonSeleccion()
{
  if (!eventoSeleccion) return;

  eventoSeleccion = false; // el evento se usa una sola vez

  if (enIntro && !saliendo)
  {
    saliendo = true;
    inicioSalida = millis();
  }
  else if (enMenu)
  {
    comenzarJuego();
  }
  else if (enNombre && millis() - inicioFin > esperaBotonFin) // se ignora el botón un instante para no confirmar sin querer
  {
    confirmarNombre();
  }
  else if (enFin && millis() - inicioFin > esperaBotonFin) // se ignora el botón un instante para no aceptar sin querer
  {
    aceptarOpcionFin();
  }
  else if (pausado && millis() - ultimoCambioPausa > 250) // el mismo botón despausa
  {
    reanudarJuego();
  }
  else if (juegoActivo() && millis() - ultimoCambioPausa > 250) // durante el juego, el botón pausa
  {
    pausarJuego();
  }
}

// ============================== CONTADOR DE PUNTOS ==============================
// 1 segundo sobrevivido = 1 punto. Arduino cuenta, acá solo se dibuja
void dibujarContador()
{
  pushStyle();
  stroke(255);
  fill(0, 180);                    // fondo oscuro para que se lea aunque pase un rayo blanco por detrás
  rect(width / 2 - 80, 8, 160, 34, 8);

  noStroke();
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(22);
  text("PUNTOS: " + puntos, width / 2, 25);
  popStyle();
}

// ============================== RANKING: LISTA ENLAZADA ==============================

// --------- INSERTAR EN EL RANKING (ordenado de mayor a menor) ---------
// Devuelve el lugar que ocupó (1 a 5) o 0 si no entró entre los 5 mejores
int insertarRanking(String nom, int p)
{
  NodoRanking nuevo = new NodoRanking(nom, p);
  int posicion = 1;

  // caso 1: la lista está vacía o el nuevo es el mejor: va primero
  if (ranking == null || p > ranking.puntos)
  {
    nuevo.siguiente = ranking;
    ranking = nuevo;
  }
  // caso 2: se busca el lugar de inserción
  else
  {
    NodoRanking anterior = ranking;
    NodoRanking actual = ranking.siguiente;
    posicion = 2;

    while (actual != null && actual.puntos >= p) // con empate queda después del que ya estaba
    {
      anterior = actual;
      actual = actual.siguiente;
      posicion++;
    }

    nuevo.siguiente = actual;
    anterior.siguiente = nuevo;
  }

  totalRanking++;

  if (totalRanking > maxRanking) // si hay más de 5, se borra el último
  {
    eliminarUltimoRanking();
  }

  if (posicion > maxRanking) // quedó último y fue el que se borró
  {
    posicion = 0;
  }
  return posicion;
}

// --------- ELIMINAR EL ULTIMO NODO ---------
void eliminarUltimoRanking()
{
  if (ranking == null) // lista vacía
  {
    return;
  }

  if (ranking.siguiente == null) // un solo nodo
  {
    ranking = null;
    totalRanking--;
    return;
  }

  NodoRanking anterior = ranking;
  NodoRanking actual = ranking.siguiente;

  while (actual.siguiente != null) // avanza hasta el último
  {
    anterior = actual;
    actual = actual.siguiente;
  }

  anterior.siguiente = null; // se corta la lista (Java libera la memoria solo)
  totalRanking--;
}

// ============================== RANKING: ARCHIVO BINARIO ==============================

// --------- GUARDAR: recorre la lista y escribe cada registro (nombre de 3 letras + puntaje int) ---------
void guardarRanking()
{
  try
  {
    DataOutputStream archivo = new DataOutputStream(new FileOutputStream(sketchPath(archivoRanking)));

    NodoRanking actual = ranking;
    while (actual != null)
    {
      archivo.writeBytes(actual.nombre); // 3 bytes (una letra por byte)
      archivo.writeInt(actual.puntos);   // 4 bytes
      actual = actual.siguiente;
    }

    archivo.close();
  }
  catch (IOException e)
  {
    println("Error al guardar el ranking: " + e);
  }
}

// --------- CARGAR: lee registro por registro hasta el final del archivo y arma la lista ---------
void cargarRanking()
{
  File f = new File(sketchPath(archivoRanking));

  if (!f.exists()) // primera vez: todavía no hay archivo
  {
    return;
  }

  try
  {
    DataInputStream archivo = new DataInputStream(new FileInputStream(f));

    while (archivo.available() >= 7) // mientras quede un registro completo (3 bytes de nombre + 4 del puntaje)
    {
      byte[] letras = new byte[3];
      archivo.readFully(letras);
      String nom = new String(letras);
      int p = archivo.readInt();
      insertarRanking(nom, p);
    }

    archivo.close();
  }
  catch (IOException e)
  {
    println("Error al cargar el ranking: " + e);
  }
}

// ============================== PANTALLA DE INGRESO DE NOMBRE ==============================
void dibujarPantallaNombre()
{
  image(fondoFin, 0, 0); // el juego congelado como quedó

  pushStyle();
  noStroke();
  fill(0, 190); // oscurece el fondo
  rect(0, 0, width, height);

  textAlign(CENTER, CENTER);

  fill(255, 0, 0);
  textSize(64);
  text("¡PERDISTE!", width / 2, 110);

  fill(255);
  textSize(28);
  text("Tus puntos: " + puntosFinal, width / 2, 175);

  fill(170);
  textSize(20);
  text("Ingresa tu nombre", width / 2, 225);

  // --- las 3 letras ---
  for (int i = 0; i < 3 && i < nombre.length(); i++)
  {
    float xLetra = width / 2 + (i - 1) * 110;
    String letra = nombre.substring(i, i + 1);

    if (i == posicionNombre) // letra que se está editando: intensa y con flechas
    {
      noStroke();
      fill(0, 255, 255);
      textSize(96);
      text(letra, xLetra, 320);
      triangle(xLetra - 12, 258, xLetra, 244, xLetra + 12, 258); // flecha arriba
      triangle(xLetra - 12, 387, xLetra, 401, xLetra + 12, 387); // flecha abajo
    }
    else // las otras: apagadas y subrayadas
    {
      stroke(0, 130, 140);
      strokeWeight(4);
      line(xLetra - 35, 375, xLetra + 35, 375);
      noStroke();
      fill(0, 130, 140);
      textSize(96);
      text(letra, xLetra, 320);
    }
  }

  // --- SUBMIT ---
  noFill();
  stroke(0, 255, 255);
  strokeWeight(2);
  rect(width / 2 - 70, 452, 140, 36);
  noStroke();
  fill(0, 255, 255);
  textSize(20);
  text("SUBMIT", width / 2, 470);

  fill(150);
  textSize(16);
  text("Joystick arriba / abajo: cambiar letra          izquierda / derecha: mover          BOTÓN: SUBMIT", width / 2, 540);
  popStyle();
}

// ------ CONFIRMAR NOMBRE: entra al ranking y pasa a la pantalla de ranking ------
void confirmarNombre()
{
  nombreFinal = nombre;
  posicionNueva = insertarRanking(nombreFinal, puntosFinal); // devuelve el lugar o 0 si no entró
  guardarRanking();

  enNombre = false;
  enFin = true;
  inicioFin = millis();
  puerto.write('F'); // Arduino pasa a elegir entre REINICIAR y MENÚ
}

// ============================== PAUSA ==============================
// true si se está jugando de verdad (no intro, menú, nombre, derrota ni pausa)
boolean juegoActivo()
{
  return !enIntro && !enMenu && !enNombre && !enFin && !pausado;
}

// ------ PAUSAR: se guarda el frame y se avisa a Arduino ------
void pausarJuego()
{
  fondoPausa = get(); // el juego congelado como está
  pausado = true;
  inicioPausa = millis();
  ultimoCambioPausa = millis();
  puerto.write('P');  // Arduino deja de calcular movimiento, puntos y luces
}

// ------ REANUDAR ------
void reanudarJuego()
{
  pausado = false;
  invulnerableHasta = invulnerableHasta + (millis() - inicioPausa); // la recuperación del golpe no corre durante la pausa
  ultimoCambioPausa = millis();
  puerto.write('R');  // Arduino sigue desde donde estaba
}

// ------ DIBUJAR PANTALLA DE PAUSA ------
void dibujarPausa()
{
  image(fondoPausa, 0, 0);

  pushStyle();
  noStroke();
  fill(0, 160); // oscurece el juego
  rect(0, 0, width, height);

  textAlign(CENTER, CENTER);
  fill(255);
  textSize(72);
  text("PAUSA", width / 2, 270);

  fill(170);
  textSize(20);
  text("BOTÓN: continuar", width / 2, 340);
  popStyle();
}
