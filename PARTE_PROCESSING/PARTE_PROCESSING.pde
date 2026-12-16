import processing.serial.Serial;      // para la comunicacion por el puerto
import java.io.*;                     // para escribir y leer el archivo binario del ranking

// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ VARIABLES ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
PImage personaje, rayos, enrique, donpollo, cuchillo, hueso, bolaQuieta, bolaLanzada, boladefuego;      // Declaracion tipo imagen de cada foto 

// ====================== DATOS QUE LLEGAN DE ARDUINO ========================
boolean caminando = false;         // si el jugador se está moviendo (para la animación)
int dashCarga = 1000;              // ms desde el último dash (0 a esperaDash)
boolean dashPendiente = false;     // true cuando llegó un dash nuevo y falta iniciar la estela
boolean eventoSeleccion = false;   // true cuando se apretó el botón de selección
int puntos = 0;                    // segundos sobrevividos (1 segundo = 1 punto). Los cuenta Arduino

// --- Dash (solo para dibujar) ---
int esperaDash = 1000;             // tiene que coincidir con ESPERA_DASH de Arduino

// --- Estela que deja el dash ---
float anteriorX, anteriorY;        // posicion estela
int anteriorDireccion = 1;         // hacia dónde miraba el gato cuando hizo el dash
int transparencia = 0;             // se va desvaneciendo

// --- Dibujo de corazon de vida --- 
int[][] figura = {
  {0, 1, 0, 1, 0},
  {1, 1, 1, 1, 1},
  {1, 1, 1, 1, 1},
  {0, 1, 1, 1, 0},
  {0, 0, 1, 0, 0}
};
int posX = 5;                     // pocision inicial en x
int posY = 5;                     // posicion inicial en y
int tam = 4;                      // tamaño de corazon

// --- Posicion de dibujo del cuadrado blanco ---
int limiteX = 350; // esquina superior izquierda
int limiteY = 150;
int tamCaja = 300; // lado del cuadrado blanco

// ========================= ATAQUES ============================
int cantidadAtaques = 4;             // cuántos tipos de ataque hay 
int ataqueActual = -1;               // -1 = descanso, 0 = huesos, 1 = cruz, 2 = cuchillos, 3 = el de cálculo numérico
int contador = 0;                    // frames que lleva el ataque actual 
int pausaAtaques = 20;               // frames de descanso entre un ataque y el siguiente (20 pasadas)

// --- Daño y recuperación ---
float radioHitbox = 12;              // la caja de colisión del jugador es un cuadrado de 24x24
int invulnerableHasta = 0;           // tiempo hasta el cual será invulnerable
int tiempoRecuperacion = 1500;       // ms sin poder perder vida después de un golpe (se lo suma al tiempo actual para sacar hasta cuando es invulnerable)

// ----- ATAQUE 0: HUESOS -----
int numHuesos = 12;                         // cantidad de columnas de huesos (cada columna tiene 2 huesos, uno arriba y otro abajo)
int anchoColumna = 25;                      // separacion entre cada hueso
float huecoHueso = 130;                     // alto del pasillo libre
float amplitudHueso = 60;                   // cuánto sube y baja el pasillo
float velocidadOnda = 0.05;                 // qué tan rápido serpentea (radianes por frame)
float desfaseOnda = 0.5;                    // diferencia de la onda entre una columna y la siguiente
int avisoHuesos = 45;                       // frames de aviso (no hacen daño)
int duracionHuesos = 150;                   // frames peligrosos (hacen daño)
int ajusteHueso = 6;                        // hitbox del hueso
int anchoHueso = 27, largoHueso = 180;      // tamaño del png
float anguloHuesos = 0;                     // 0 = normal, 90° = rotado (se sortea en cada ataque)

// ----- ATAQUE 1: CRUZ -----
float cruzX, cruzY;                         // ubicacion del centro de la cruz
int tiempoSeguimiento = 30;                 // frames en que la cruz sigue al jugador 
int tiempoBloqueo = 35;                     // frames con la cruz fija
int tiempoDisparo = 20;                     // frames en que los rayos hacen daño
int anchoCruz = 120;                        // grosor de los rayos de la cruz (+)
int largoRayo = 700;                        // mitad del largo de los rayos: alcanza para cubrir toda la pantalla

// ----- ATAQUE 2: CUCHILLOS -----
int olas = 3;                               // cuántas olas tiene el ataque
int ola = 0;                                // ola actual (va sumando en cada pasada)
int ladoOla = 0;                            // de dónde vienen: 0 = arriba, 1 = derecha, 2 = abajo, 3 = izquierda
int casillas = 9;                           // casillas en total, 7 con cuchillos y 2 libres
int[] patron = new int[casillas];           // lugar para la cantidad de casillas
int esperaCuchillos = 25;                   // frames de aviso
int velCuchillos = 10;                      // píxeles que avanza en cada pasada
float hitAnchoCuch = 20, hitLargoCuch = 80; // HITBOX
int largoCuchillo = 84;                     // tamaño del png // sirve para medir la distancia de separacion al cuadro blanco cuando aparecen los cuchillos

// ------ ATAQUE 3: BOLA DE FUEGO -------
int pasadasInterceptor = 3;              // cantidad de pasadas que hace la bola en un ataque
int pasadaInterceptor = 0;               // pasada actual
int esperaInterceptor;                   // frames de aviso antes de lanzarla (entre 0 y 40, se sortea en cada ataque)
int velocidadInterceptor = 10;           // velocidad de la bola al atacar (píxeles por frame)
int velocidadBorde = 8;                  // velocidad a la que se desplaza por el borde durante el aviso (píxeles por frame)
int ladoInterceptor = 0;                 // de dónde sale: 0 = arriba, 1 = derecha, 2 = abajo, 3 = izquierda

float posicionBorde = 0;                 // posición actual de la bola sobre el borde (en X si sale de arriba o abajo, en Y si sale de los costados)
float posicionObjetivo = 0;              // posición del borde que intenta alcanzar durante el aviso (sale de la predicción)
float posicionFijada = 0;                // posición definitiva sobre el borde al comenzar el ataque

float avanceInterceptor = 0;             // cuánto avanzó la bola hacia el interior del cuadro
float hitAnchoInterceptor = 20;          // ancho de la hitbox de la bola
float hitLargoInterceptor = 80;          // largo de la hitbox de la bola
int largoInterceptor = 84;               // tamaño visual de la bola (sirve para que salga justo afuera del cuadro)

// --- datos para predecir el movimiento del personaje ---
float jugadorAnteriorX = 500;            // posición del personaje en el frame anterior
float jugadorAnteriorY = 300;
float prediccionX = 500;                 // posición estimada del personaje para cuando llegue la bola
float prediccionY = 300;

float velocidadJugadorX = 0;             // velocidad estimada del personaje (píxeles por frame, derivada numérica)
float velocidadJugadorY = 0;

// =========================== INTRO ==============================
boolean enIntro = true;                                  // true = se está mostrando la presentación
boolean saliendo = false;                                // true = terminó el último diálogo y la pantalla se oscurece
int lineaActual = 0;                                     // variable de control para el diálogo que se muestra
int inicioIntro, inicioLinea, inicioSalida;              // millis() en que empezó cada etapa

String[] nombres = {"Don Pollo", "Enrique"};
int[] quienHabla = {1, 0, 1, 0, 1, 0, 1};                // 0 = Don Pollo, 1 = Enrique

String[] dialogos = {
  "No deberías estar aquí...",
  "Nadie recuerda cómo llegó.",
  "Las luces se apagaron hace mucho tiempo.",
  "Dicen que alguien logró salir... Mentira.",
  "Diez latidos. Eso es todo lo que tienes.",
  "Algo te observa desde la oscuridad.",
  "Que empiece el juego. Y no mires atrás..."
};

float msPorLetra = 50;                                   // tiempo entre cada letra de escritura (más chico = más rápido)
int pausaDialogo = 1500;                                 // espera después de escribir cada línea (ms)
int duracionTransicion = 2500;                           // duración del fundido de entrada y de salida (ms)

// --- Posición de los personajes en la intro ---
int polloX = 100; // width
int ranaX = 450;
int personajesY = 40; // height

// =================== MENÚ DE SELECCIÓN DE PERSONAJE =======================
boolean enMenu = false;                                                                      // true mientras se muestra el menú
PImage[] opciones = new PImage[4];                                                           // imágenes de los personajes elegibles (se completa en el setup)
String[] archivosPersonajes = {"gatito.png", "amongus.png", "patito.png", "homero.png"};     // nombres de los archivos
String[] nombresPersonajes = {"Gatito", "Among Us", "Patito", "Homero"};                     // nombres de los personajes

int seleccion = 0;                                                                           // personaje elegido (0 a 3) (lo calcula Arduino)
float separacion = 300;                                                                      // distancia horizontal entre un personaje y el siguiente

// ============================= PAUSA ======================================
boolean pausado = false;      // true mientras el juego está en pausa
PImage fondoPausa;            // captura del juego al pausar
int inicioPausa = 0;          // millis() en que se pausó
int ultimoCambioPausa = 0;    // para no pausar y despausar dos veces con un solo toque

// ========================= PANTALLA DE DERROTA ============================
boolean enFin = false;      // true cuando la vida llegó a 0
int inicioFin = 0;          // millis() en que se perdió (para no aceptar el botón enseguida)
int esperaBotonFin = 600;   // ms en los que se ignora el botón apenas se pierde
int opcionFin = 0;          // 0 = REINICIAR, 1 = MENÚ DE PERSONAJES. Lo calcula Arduino

// --- Ingreso de nombre ---
boolean enNombre = false;    // true mientras se escribe el nombre de 3 letras
String nombre = "AAA";       // nombre que se está escribiendo. Lo calcula Arduino
int posicionNombre = 0;      // letra que se está editando (0 a 2). Lo calcula Arduino
String nombreFinal = "";     // nombre confirmado, el que entra al ranking (inicialmente vacio)

// ================= RANKING (LISTA ENLAZADA + ARCHIVO BINARIO) ========================
class NodoRanking                    // cada nodo guarda un nombre, un puntaje y apunta al siguiente
{
  String nombre;
  int puntos;
  NodoRanking siguiente;

  NodoRanking(String n, int p)       // constructor de cada nodo (recibe los datos y los agrega a la lista)
  {
    nombre = n;
    puntos = p;
    siguiente = null;
  }
}

NodoRanking ranking = null;                        // primer nodo (es como un puntero pero en java no se puede usar *)
int totalRanking = 0;                              // cantidad de nodos en la lista
int maxRanking = 5;                                // se guardan los 5 mejores
int posicionNueva = 0;                             // lugar que ocupó la partida recién terminada (0 = no entró)
int puntosFinal = 0;                               // puntos de la partida que se perdió
int centroFinX = 320;                              // centro de la parte izquierda de la pantalla de derrota

// ========================== COMUNICACION ARDUINO =========================
Serial puerto;

                                      // ■■■■■■■■■■■■■■■■■■■■■ CLASE JUGADOR ■■■■■■■■■■■■■■■■■■■■■
// Arduino manda la posición y hacia dónde mira (solo se guarda, se anima y se dibuja)
class Jugador 
{
  int vida = 10;                  // vida actual
  float x = 500;                  // posicion (la actualiza Arduino)
  float y = 300;                  // posicion (la actualiza Arduino)
  int direccionMirada = 1;        // 1 para un lado, -1 para voltear la imagen (la actualiza Arduino)

  // --- Animación de caminata --- 
  float animFase = 0;             // acumula el "tiempo" de la caminata // se usa como angulo en el seno
  float animIntensidad = 0;       // 0 = quieto, 1 = caminando a pleno

  // -------- FUNCION ANIMAR PERSONAJE --------
  void animar(boolean caminando) 
  {
    // --- Intensidad de Animacion ---
    if (caminando)
    {
      animIntensidad = animIntensidad + 0.05;           // aumenta la intensidad
    }
    else
    {
      animIntensidad = animIntensidad - 0.05;           // baja la intensidad
    }
    animIntensidad = constrain(animIntensidad, 0, 1);   // no pasa de 0 ni de 1
    
    // --- Fase de la animacion ---
    if (caminando)                                          // La fase avanza solo si se mueve
    {
      animFase = animFase + 0.25;                           // sube indefinidamente, permite generar el movimiento con sin()
    }
  }

  // -------- FUNCION MOSTRAR ----------------
  void mostrar() 
  {
    // --- Cálculo de los efectos ---
    float rebote = abs(sin(animFase)) * 6 * animIntensidad;         // pixeles que salta el personaje (positivo entre 0 y 6)
    float balanceo = sin(animFase) * 0.15 * animIntensidad;         // cuanto se inclina para los lados (entre -0,15 y 0,15 radianes)

    pushMatrix();                                                   // guarda datos actuales de origen, rotacion y escala
    
      translate(x, y - rebote);                                     // mueve el origen hacia arriba para dibujar el personaje como si saltara
      rotate(balanceo);                                             // rota los ejes y al dibujar se ve inclinado
      scale(direccionMirada, 1);                                    // lo gira dependiendo donde mira (invierte el eje si mira al otro lado)
      imageMode(CENTER);                                            // para dibujar la imagen a partir de su centro
      image(personaje, 0, 0, 60, 60);                               // dibuja al personaje con los efectos de rebote y balanceo
      
      imageMode(CORNER);                                            // vuelve al modo de imagen normal 
    popMatrix();                                                    // vuelve a los datos originales
  }
}
Jugador jugador;  // declara la variable jugador de tipo Jugador

// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ SETUP ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
void setup() 
{
  size(1000, 600);                                        // tamaño pantalla

  // --- Cargar imagenes ---
  for (int i = 0; i < opciones.length; i++) 
  {
    opciones[i] = loadImage(archivosPersonajes[i]);       // carga los personajes
  }
  personaje = opciones[0];                                // establece el primero por defecto
  rayos = loadImage("rayos.png");
  enrique = loadImage("prueba.png");
  donpollo = loadImage("donpollo.png");
  cuchillo = loadImage("cuchillo.png");
  hueso = loadImage("hueso.png");
  bolaQuieta = loadImage("bolaquieta.png");
  bolaLanzada = loadImage("bolalanzada.png");
  rayos.resize(1000, 600);                                // escala la imagen de rayos para que quede con la misma medida que la pantalla

  jugador = new Jugador();                                // se crea el OBJETO tipo 'Jugador' antes de abrir el puerto, porque serialEvent() lo usa

  cargarRanking();                                        // lee el archivo binario y arma la lista

  inicioIntro = millis();                                 // tiempo inicial
  inicioLinea = millis();                                 // tiempo inicial de cada subtítulo

  // -------- COMUNICACION SERIAL -------
  printArray(Serial.list());                              // muestra los puertos disponibles
  puerto = new Serial(this, Serial.list()[1], 115200);    // SELECCIONAR EL PUERTO CORRECTO EN [1] (115200 igual que en Arduino) // abre el puerto serie
  puerto.bufferUntil('\n');                               // le dice a Processing que junte los bytes que van llegando y avise recién cuando llegue un \n
}

// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ DRAW ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
void draw() 
{
  // ----- BOTON SELECCION -----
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
  
    // -------- PAUSA ---------
  if (pausado)
  {
    dibujarPausa();
    return;
  }

  // -------- INGRESO DE NOMBRE ---------
  if (enNombre)
  {
    dibujarPantallaNombre();
    return;
  }

  // -------- DERROTA: ranking y opciones ---------
  if (enFin)
  {
    dibujarPantallaFin();
    return;
  }

  // -------- JUEGO --------
  background(0);

  dibujarRayos();                     // dibuja el efecto cuando hay poca vida 
  dibujarCorazones();                 // dibuja los corazones (encima del efecto de poca vida)
  dibujarEstelaDash();                // dibuja el mismo personaje en la posicion que se hizo el dash
  dibujarCuadroBlanco();              // cuadro donde se mueve el personaje
  actualizarAtaques();                // elige, dibuja y revisa los golpes del ataque actual
  dibujarBarraDash();                 // dibuja la barra cargandose
  dibujarContador();                  // contador de puntos

  // ---- dibujar al personaje con animaciones ----
  jugador.animar(caminando);                                                    // caminando viene de Arduino
  if (millis() < invulnerableHasta && (frameCount / 5) % 2 == 0) tint(255, 70); // parpadea mientras se recupera de un golpe
  jugador.mostrar();                                                            // dibujar
  noTint();

  // ---- SI SE QUEDÓ SIN VIDAS ----
  if (jugador.vida <= 0)
  {
    puntosFinal = puntos;   // puntos de esta partida (todavía no entra al ranking: falta el nombre)

    enNombre = true;        // primero se pide el nombre
    inicioFin = millis();
    puerto.write('N');      // Arduino deja de mover al jugador y pasa a editar el nombre
  }
}

// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ FUNCIONES ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

// ============== RECIBIR DATOS DE ARDUINO ==============
// Formato: x,y,direccion,caminando,dashEvento,dashCarga,anteriorX,anteriorY,anteriorDireccion,seleccion,seleccionEvento,opcionFin,puntos,nombre,posicionNombre

void serialEvent(Serial p)                       // se ejecuta automaticamente cuando llegan datos por el puerto serie
{
  String mensaje = p.readStringUntil('\n');      // lee los datos hasta entontrar un salto de linea

  if (mensaje == null) return;                   // verificacion

  mensaje = trim(mensaje);                       // trim() le saca al texto los espacios y los saltos de línea que tenga al principio y al final (llega con un \r y \n al final que hay que borrar)
  String[] datos = split(mensaje, ',');          // split() corta un texto en pedazos cada vez que encuentra un separador, y devuelve un arreglo con los pedazos, sin el separador. Forma un arreglo de 15 datos

  if (datos.length != 15)                        // paquete incompleto (se ignora)
  {
    return; 
  }
  
  jugador.x = int(datos[0]);                         // dato de la posicion en x
  jugador.y = int(datos[1]);                         // dato de la posicion en y
  jugador.direccionMirada = int(datos[2]);           // dato de hacia donde mira
  caminando = (int(datos[3]) == 1);                  // dato de si se está moviendo

  if (int(datos[4]) == 1) dashPendiente = true;      // evento: se hizo un dash
  dashCarga = int(datos[5]);                         // dato de cuanto lleva cargado
  anteriorX = int(datos[6]);                         // dato de la posicion de la estela en x
  anteriorY = int(datos[7]);                         // dato de la posicion de la estela en y
  anteriorDireccion = int(datos[8]);                 // dato hacia donde miraba

  seleccion = int(datos[9]);                         // dato de que personaje está marcado en el menú
  if (int(datos[10]) == 1) eventoSeleccion = true;   // evento: se apretó el botón de seleccion

  opcionFin = int(datos[11]);                        // dato de la opción marcada en la pantalla de derrota
  puntos = int(datos[12]);                           // dato de puntos acomulados
  nombre = datos[13];                                // dato del nombre de 3 letras que se está escribiendo
  posicionNombre = int(datos[14]);                   // dato de la posicion de la letra que se está cambiando
}

// ============================== RANKING: ARCHIVO BINARIO ==============================

// --------- CARGAR RANKING (leer archivo y armar lista) ---------
void cargarRanking()
{
  File f = new File(dataPath("ranking_nombres.bin"));                           // crea un objeto tipo File y busca el archivo en la carpeta data

  if (!f.exists())                                                              // verifica si el archivo existe (puede estar el caso donde no hay nada que cargar)
  {
    return;
  }

  try                                                                           // como el if (f == NULL) de java, si hay un error pasa a catch y no cierra el programa
  {
    DataInputStream archivo = new DataInputStream(new FileInputStream(f));      // se crea la variable 'archivo', abre el archivo en modo lectura

    while (archivo.available() >= 7)                                            // mientras quede un registro completo (3 bytes de nombre + 4 del puntaje)
    {
      byte[] letras = new byte[3];                                              // crea un arreglo de 3 bytes
      archivo.readFully(letras);                                                // lee el nombre 
      String nom = new String(letras);                                          // convierte los bytes en letras
      int p = archivo.readInt();                                                // lee los 4 bytes de puntos 
      
      insertarRanking(nom, p);                                                  // le pasa los datos a la funcion de intertarRanking para que arme la lista                          
    }

    archivo.close();                                                            // cierra el archivo
  }
  // --- en caso de error imprime el mensaje en la consola ---
  catch (IOException e)
  {
    println("Error al cargar el ranking: " + e);
  }
}

// --------- GUARDAR: recorre la lista y escribe cada registro (nombre de 3 letras + puntaje int) ---------
void guardarRanking()
{
  try
  {
    DataOutputStream archivo = new DataOutputStream(new FileOutputStream(dataPath("ranking_nombres.bin")));

    NodoRanking actual = ranking;
    while (actual != null)
    {
      archivo.writeBytes(actual.nombre); // 3 bytes (un byte por letra)
      archivo.writeInt(actual.puntos);   // 4 bytes
      actual = actual.siguiente;         // PASA AL PRÓXIMO NODO
    }

    archivo.close();
  }
  catch (IOException e)
  {
    println("Error al guardar el ranking: " + e);
  }
}

// ============================== RANKING: LISTA ENLAZADA ==============================

// --------- INSERTAR EN EL RANKING (ordenado de mayor a menor) ---------
// Devuelve el lugar que ocupó (1 a 5) o 0 si no entró entre los 5 mejores
int insertarRanking(String nom, int p)
{
  NodoRanking nuevo = new NodoRanking(nom, p);                      // crea un nodo con su puntero 'nuevo' 
  int posicion = 1;                                                 // variable que devuelve al final

  // --- la lista está vacía o el nuevo es el mejor (va primero) ---
  if (ranking == null || p > ranking.puntos)
  {
    nuevo.siguiente = ranking;                                      // el primero anterior ahora es el siguiente
    ranking = nuevo;                                                // el actual ahora es el nuevo primero
  }
  // --- se busca el lugar de inserción --- 
  else
  {
    NodoRanking anterior = ranking;                                 // los guarda por si hay que cambiar los punteros en el medio
    NodoRanking actual = ranking.siguiente;                         // compara con el próximo 
    posicion = 2;

    while (actual != null && actual.puntos >= p)                    // con empate queda después del que ya estaba
    {
      anterior = actual;                                            // el que estaba en esa posicion sigue normal
      actual = actual.siguiente;                                    // ahora pasa a comparar con el próximo
      posicion++;
    }
    
    // --- cuando no se cumple alguna de las 2 condiciones (se establece en un lugar) --- 
    nuevo.siguiente = actual;                                       // el nodo nuevo apunte al nodo que va a quedar después de él
    anterior.siguiente = nuevo;                                     // el nodo que queda antes apunte al nuevo
  }

  totalRanking++;                                                   // cantidad de nodos

  if (totalRanking > maxRanking)                                    // si hay más de 5, se borra el último
  {
    eliminarUltimoRanking();
  }

  if (posicion > maxRanking)                                        // quedó último y fue el que se borró
  {
    posicion = 0;
  }
  return posicion;                                                  // envia de vuelta posicion para dibujar en amarillo el nombre que acaba de jugar
}

// --------- ELIMINAR EL ULTIMO NODO ---------
void eliminarUltimoRanking()
{
  NodoRanking anterior = ranking;
  NodoRanking actual = ranking.siguiente;

  while (actual.siguiente != null)                                 // avanza hasta el último
  {
    anterior = actual;                                             // puntero o referencia de cada nodo
    actual = actual.siguiente;
  }

  anterior.siguiente = null;                                       // se corta la lista
  totalRanking--;                                                  // vuelve a 5 
}

// ================================ BOTON DE SELECCION ========================================
// Arduino avisa cuando se apretó y acá se decide qué hace según la pantalla
void actualizarBotonSeleccion()
{
  if (!eventoSeleccion) return;                                 // no se apretó el boton

  eventoSeleccion = false;                                      // el evento se usa una sola vez

  if (enIntro && !saliendo)                                     // salta la intro
  {
    saliendo = true;
    inicioSalida = millis();
  }
  else if (enMenu)                                              // confirma el personaje
  {
    comenzarJuego();
  }
  else if (enNombre && millis() - inicioFin > esperaBotonFin)   // se ignora el botón un instante para no confirmar sin querer
  {
    confirmarNombre();
  }
  else if (enFin && millis() - inicioFin > esperaBotonFin)      // se ignora el botón un instante para no aceptar sin querer
  {
    aceptarOpcionFin();
  }
  else if (juegoActivo() && millis() - ultimoCambioPausa > 250) // durante el juego, el botón pausa
  {
    pausarJuego();
  }
  else if (pausado && millis() - ultimoCambioPausa > 250)       // el mismo botón despausa
  {
    reanudarJuego();
  }
  
}

// ================================== CINEMÁTICA DE PRESENTACIÓN ==========================================
void dibujarIntro() 
{
  int ahora = millis();                                                               // tiempo para usar en los calculos de tiempo

  String texto = dialogos[lineaActual];                                               // guarda la linea a donde está ubicado

  if (!saliendo && ahora - inicioLinea > texto.length() * msPorLetra + pausaDialogo)  // mientras no sea saliendo de la presentacion y pasó mas tiempo para cada frase, pasa a la siguiente
  {
    if (lineaActual < dialogos.length - 1)                                            // se fija si hay otro dialogo
    {
      lineaActual++;
      inicioLinea = ahora;
    } 
    else                                                                              // si ya pasaron todas las frases, empieza la salida
    {
      saliendo = true;
      inicioSalida = ahora;
    }
  }

  // --- dialogos ---
  texto = dialogos[lineaActual];
  int hablando = quienHabla[lineaActual];                                              // 0 habla don pollo y 1 habla enrique
  boolean hablaPollo = (hablando == 0);                                                // condicion para que sea true si le toca a donpollo, si es falsa es enrique

  // --- efecto máquina de escribir ---
  int letras = constrain(int((ahora - inicioLinea) / msPorLetra), 0, texto.length());  //cantidad de letras que va aumentando (constrain limita entre 0 y la cantidad de letras de esa linea)
  boolean escribiendo = (letras < texto.length());                                     // condicion para que sea true si todavia no termina la frase

  // --- Saltito del personaje al hablar ---
  int saltito = 0;
  if (escribiendo) 
  {
    saltito = int(abs(sin(ahora * 0.02)) * 4);                 // 4 es la amplitud máxima y 0.02 la velocidad (puede dibujarlo 4 pixeles hacia arriba como máximo)
  }

  pushStyle();                                                 // guarda la configuracion de colores

    background(0);
  
    // --- PERSONAJES EN INTRO ---
    if (hablaPollo) 
    {
      tint(255);                                                 // tint es para la transparencia (si habla pollo se ve por completo y el otro mas transparente)
      image(donpollo, polloX, personajesY - saltito);
      tint(90);
      image(enrique, ranaX, personajesY);
    }
    else                                                         // caso contrario (pollo mas transparente y la rana se ve completo)
    {
      tint(90);
      image(donpollo, polloX, personajesY);
      tint(255);
      image(enrique, ranaX, personajesY - saltito);
    }
    noTint();                                                    // quita los efectos de cualquier tint
  
    // --- DIBUJA SUBTÍTULOS ---
    textAlign(CENTER, CENTER);                             // da la colocacion centrada
    textSize(25);                                          // tamaño de los nombres
    if (hablaPollo) 
    {
      fill(255, 200, 0);                                   // color amarillo
    } 
    else 
    {
      fill(140, 220, 60);                                  // color verde
    }
    text(nombres[hablando], width / 2, 470);               // dibuja el nombre
  
    textAlign(LEFT, CENTER);                               // de izquierda a derecha
    textSize(30);
    fill(255);
    float xTexto = ((width/2) - (textWidth(texto) / 2));   // posicion para que quede centrada en el eje X
    text(texto.substring(0, letras), xTexto, 520);         // le va pasando de a poco las letras
  
    // --- SKIP DE INTRO ---
    textAlign(RIGHT, BOTTOM);                              // de derecha a izquierda
    textSize(12);
    fill(100);                                             // gris, para que no distraiga
    text("SKIP <BOTÓN MEDIO>", width - 20, height - 15);
  
    // --- TRANSICION ---
    float transicion = 0;
    if (ahora - inicioIntro < duracionTransicion)                                                // transicion cuando arranca el programa
    {
      transicion = map(ahora - inicioIntro, 0, duracionTransicion, 255, 0);                      // valor para la opacidad del cuadro negro (de 255 a 0 hasta que llegue a duracionTransicion y queda en 0)
    }
    if (saliendo)                                                                                // transicion cuando termina la intro
    {
      transicion = constrain(map(ahora - inicioSalida, 0, duracionTransicion, 0, 255), 0, 255);  // valor para la opacidad del cuadro negro (de 0 a 255 se oscurece la pantalla)
    }
    
    noStroke();                                                     // sin bordes
    fill(0, transicion);                                            // fill(negro, transparencia)
    rect(0, 0, width, height);                                      // cuadro negro que ocupa toda la pantalla

  popStyle();                                                     // restaura la configuracion de colores

  // --- Entra el menú ---
  if (saliendo && ahora - inicioSalida >= duracionTransicion) 
  {
    enIntro = false;                      // quita la intro
    enMenu = true;                        // sigue el menú de selección de personaje
    puerto.write('M');                    // Arduino pasa a mover la selección con el joystick (modo MENU)
  }
}

// ============================== MENÚ DE SELECCIÓN DE PERSONAJE =====================================
// ------------ DIBUJAR MENÚ ------------------
void dibujarMenu() 
{
  int n = opciones.length;                                    // variable para controlar en que personaje está
  pushStyle();                                                // guarda una copia de los estilos visuales y despues los reestablece
  
    background(0);                                              // fondo negro
  
    // --- Título ---
    fill(255);                                                  // letra blanca
    textAlign(CENTER, CENTER);                                  // modo de texto en el centro
    textSize(52);                                               // tamaño de letra
    text("¿A quién vas a condenar?", width / 2, 70);
  
    // --- Los vecinos ---
    int anterior = seleccion - 1;
    if (anterior < 0)                                           // si se pasó por abajo del último
    {
      anterior = n - 1;                                         // vuelve al último
    }
    int siguiente = seleccion + 1;
    if (siguiente >= n)                                         // si se pasó por arriba del último
    {
      siguiente = 0;                                            // vuelve al primero
    }
  
    // --- Pasar datos para 3 personajes ---
    dibujarPersonaje(opciones[anterior], width / 2 - separacion, 210, 100);     // izquierda, chico y apagado
    dibujarPersonaje(opciones[siguiente], width / 2 + separacion, 210, 100);    // derecha, chico y apagado
    dibujarPersonaje(opciones[seleccion], width / 2, 330, 255);                 // centro, grande y completo
  
    // --- Nombre del personaje principal ---
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(40);
    text(nombresPersonajes[seleccion], width / 2, 440);

  popStyle();
}

// ------------ DIBUJAR PERSONAJES EN MENU ----------------
void dibujarPersonaje(PImage img, float x, float tam, float opacidad) 
{
  tint(255, opacidad);                // aplica efecto de opacidad
  imageMode(CENTER);
  image(img, x, 290, tam, tam);
  imageMode(CORNER);
  noTint();                           // quita el efecto de opacidad
}

// ================================= FUNCIONES DENTRO DEL JUEGO ===================================

// -------- COMIENZA EL JUEGO ----------
void comenzarJuego() 
{
  personaje = opciones[seleccion];
  enMenu = false;
  enFin = false;
  enNombre = false;
  pausado = false;
  resetearJuego();                     // deja todo como al principio
  puerto.write('J');                   // Arduino empieza a calcular el movimiento del juego
}

// -------- DEJA EL JUEGO DESDE 0 ----------
void resetearJuego()
{
  jugador.vida = 10;
  jugador.x = 500;                          // misma posición inicial que usa Arduino
  jugador.y = 300;
  jugador.direccionMirada = 1;
  jugador.animFase = 0;
  jugador.animIntensidad = 0;

  puntos = 0;
  posicionNueva = 0;                        // posición que tendrá en el ranking (0 = no entró) // se compara con las demás posiciones para ver donde quedó

  caminando = false;
  dashPendiente = false;                    // todavia no hay un dash para hacer
  transparencia = 0;                        // transparencia el dash
  dashCarga = esperaDash;                   // empieza cargado

  ataqueActual = -1;                        // descanso: el primer ataque arranca después de la pausa
  contador = 0;                             // contador de pasadas
  invulnerableHasta = 0;
  
    // --- reiniciar ataque interceptor ---
    pasadaInterceptor = 0;
    posicionBorde = 0;
    posicionFijada = 0;
    avanceInterceptor = 0;
}

// ================================= DIBUJOS Y EFECTOS =============================================
// --------- RAYOS  ------------
void dibujarRayos() 
{
  if (jugador.vida <= 3)                                                 // empieza a dibujarlo cuando tiene poca vida
  {
    float opacidadRayos = map(sin(contador * 0.20), -1, 1, 100, 255);    // oscila entre 100 y 255 de opacidad (-1 = 100 y 1 = 255)
    tint(255, opacidadRayos);
      image(rayos, 1, 1);
    noTint();
  }
}

// -------- CORAZONES DE VIDA --------
void dibujarCorazones()
{
  fill(255, 0, 0);                                                          // color rojo
  stroke(255, 0, 0);                                                        // bordes rojos

  for (int i = 0; i < jugador.vida; i++)                                    // dibuja hasta la cantidad de vida que hay
  {
    // --- dibujo de cada corazon ---
    for (int fila = 0; fila < figura.length; fila++)                        // recorre las filas del arreglo
    {
      for (int columna = 0; columna < figura[fila].length; columna++)       // recorre las columnas del arreglo
      {
        if (figura[fila][columna] == 1)                                     // solo dibuja en los pixeles que tiene 1
        {
          float xCorazon = 5 + (posX * 5 * i + (columna * tam));           // coordenada en X (posX * 5 * i es en qué corazon está) (columna * tam es en qué pixel del corazon está)
          float yCorazon = posY + (fila * tam);                            // coordenada en Y

          rect(xCorazon, yCorazon, tam, tam);
        }
      }
    }
  }
}

// ----- DIBUJAR ESTELA DEL DASH -----
void dibujarEstelaDash() 
{
  // --- Arduino avisó que se hizo un dash: arranca la estela --- 
  if (dashPendiente)
  {
    transparencia = 150;
    dashPendiente = false;
  }
  
  // --- dibuja hasta que se apaga ---
  if (transparencia > 0) 
  {
    pushMatrix();                             // solo modifica la estela hasta popMatrix()
    
      translate(anteriorX, anteriorY);        // posicion donde estaba antes del dash (la manda Arduino)
      scale(anteriorDireccion, 1);            // lo escala dependiendo la direccion que tenia en el eje X
        tint(255, transparencia);             // se desvanece de a poco
          imageMode(CENTER);
          image(personaje, 0, 0, 60, 60);     // imprime la estela
          imageMode(CORNER);
        noTint();

    popMatrix();

    transparencia = transparencia - 3;        // se reduce la transparencia 
  }
}

// -------- CUADRADO BLANCO --------
void dibujarCuadroBlanco() 
{
  noFill();                                    // sin pintar el interior
  stroke(255);                                 // bordes blancos
  rect(limiteX, limiteY, tamCaja, tamCaja);
}

// -------- BARRA DE DASH (solo aparece mientras se carga) --------
void dibujarBarraDash() 
{
  if (dashCarga < esperaDash)                                  // dashCarga viene de Arduino
  {
    float anchoBarra = map(dashCarga, 0, esperaDash, 150, 0);  // se achica de 150 a 0 píxeles
    stroke(0);                                                 // bordes negros
    fill(26, 82, 140);                                         // color azulado
    rect(425, 465, anchoBarra, 5);
  }
}

// --------- CONTADOR DE PUNTOS -----------
void dibujarContador()
{
  pushStyle();
    stroke(100);                            // bordes grises
    fill(0);                                // fondo oscuro para que se lea aunque pase un rayo blanco por detrás
    rect(width / 2 - 75, 8, 150, 34);       // rectángulo que lo rodea
  
    noStroke();
    fill(255);
    textAlign(CENTER, CENTER);              
    textSize(20);
    text("PUNTAJE: " + puntos, width / 2, 25);  // texto de puntos
  popStyle();
}

// ======================================= PAUSA =============================================
// ------------- VER SI ESTÁ EN EL JUEGO O EN PAUSA ----------------
boolean juegoActivo()
{
  return !enIntro && !enMenu && !enNombre && !enFin && !pausado;
}

// ------------ PAUSAR --------------
void pausarJuego()
{
  fondoPausa = get();              // toma una imagen del juego en ese momento para ponerla de fondo
  pausado = true;                  // para dubujar el menu de pausa
  inicioPausa = millis();          // instante en la que empezó la pausa (para mantener bien los puntos)
  ultimoCambioPausa = millis();    // instante en la que empezó la pausa (para que el boton de seleccion no se aprete al instante)
  puerto.write('P');               // se avisa a Arduino y deja de calcular movimiento, puntos y luces (modo PAUSA)
}

// ----------- REANUDAR ------------
void reanudarJuego()
{
  pausado = false;                                                    // ya no dibuja el menu de pausa
  invulnerableHasta = invulnerableHasta + (millis() - inicioPausa);   // la recuperación del golpe no corre durante la pausa (calcula el nuevo tiempo)
  ultimoCambioPausa = millis();                                       // instante en la que terminó la pausa (para que el boton de seleccion no se aprete al instante)
  puerto.write('R');                                                  // le avisa a Arduino y sigue desde donde estaba
}

// ---------- DIBUJAR PANTALLA DE PAUSA ---------
void dibujarPausa()
{
  image(fondoPausa, 0, 0);                        // usa la imagen que tomó en pausarJuego()

  pushStyle();
  
    noStroke();
    fill(0, 200);                                 // oscurece el juego
    rect(0, 0, width, height);                    // rectángulo que oscurece la pantalla
  
    textAlign(CENTER, CENTER);
    fill(255);
    textSize(50);
    text("PAUSA", width / 2, 300);               // texto de pausa
  
  popStyle();
}

// ============================== PANTALLA DE INGRESO DE NOMBRE ==============================
void dibujarPantallaNombre()
{
  background(0);

  pushStyle();
  
    noStroke();
    textAlign(CENTER, CENTER);
    
    // --- texto de arriba ---
    fill(220, 0, 0);
    textSize(64);
    text("TU DESTINO ESTABA ESCRITO", width / 2, 110);
    
    // --- texto de puntaje ---
    fill(150);
    textSize(28);
    text("Puntaje final: " + puntosFinal, width / 2, 175);
  
    // --- las 3 letras ---
    for (int i = 0; i < 3; i++)
    {
      float xLetra = width / 2 + (i - 1) * 110;                       // posicion en X
      char letra = nombre.charAt(i);                                  // la letra a dibujar (es como letra = nombre[i] de lenguaje C)
  
      if (i == posicionNombre)                                           // letra que se está editando
      {
        noStroke();
        fill(40, 184, 153);
        textSize(96);
        text(letra, xLetra, 320);
        triangle(xLetra - 12, 258, xLetra, 244, xLetra + 12, 258);    // flecha arriba (son 3 pares de puntos para cada vértice)
        triangle(xLetra - 12, 387, xLetra, 401, xLetra + 12, 387);    // flecha abajo
      }
      else                                                               // las otras letras 
      {
        stroke(0, 100, 0);
        noStroke();
        fill(6, 64, 43);
        textSize(96);
        text(letra, xLetra, 320);
      }
    }
  
    // --- aceptar ---
    noFill();
    stroke(40, 184, 153);
    strokeWeight(2);                             // tamaño de bordes
    rect(width / 2 - 70, 452, 140, 36);          
    noStroke();
    fill(40, 184, 153);
    textSize(20);
    text("ACEPTAR", width / 2, 470);
}

// ------ CONFIRMAR NOMBRE: (entra al ranking y pasa a la pantalla de ranking) ------
void confirmarNombre()
{
  nombreFinal = nombre;                                            // guarda el nombre que se aceptó
  posicionNueva = insertarRanking(nombreFinal, puntosFinal);       // devuelve el lugar o 0 si no entró
  guardarRanking();                                                // guarda el archivo

  enNombre = false;
  enFin = true;
  inicioFin = millis();                                            // para ignorar el boton por unos segundos
  puerto.write('D');                                               // Arduino pasa a elegir entre REINICIAR y MENÚ
}

// =============================== PANTALLA DE DERROTA ===================================
void dibujarPantallaFin()
{
  background(0);

  pushStyle();
  
    noStroke();
    textAlign(CENTER, CENTER);
  
    // ----- parte izquierda (mensaje, puntos y opciones) -----
    fill(40, 184, 153);
    textSize(58);
    text(nombreFinal + ": " + puntosFinal + " PUNTOS", centroFinX, 150);
    
    // --- opciones ---
    fill (255);
    dibujarOpcionFin("REINICIAR", 320, opcionFin == 0);              // pasa los datos a la funcion y un true o false si es la seleccionada o no
    dibujarOpcionFin("MENÚ DE PERSONAJES", 385, opcionFin == 1);
  
    // ----- parte derecha (ranking) -----
    stroke(100);
    line(640, 110, 640, 500);                // separador
    noStroke();
    dibujarRanking();                        // dibuja la los datos de la lista enlazada
  popStyle();
}

// ------ DIBUJA UNA OPCION (la seleccionada con más intensidad) ------
void dibujarOpcionFin(String texto, float y, boolean seleccionada)
{
  textSize(32);
  if (seleccionada)
  {
    fill(255);       // blanco intenso
  }
  else
  {
    fill(255, 90);   // blanco apagado
  }
  text(texto, centroFinX, y);
}

// ------ DIBUJA EL RANKING (recorre la lista enlazada) ------
void dibujarRanking()
{
  // --- título ---
  textAlign(CENTER, CENTER);
  fill(255);
  textSize(32);
  text("MEJORES PUNTAJES", 810, 150);

  // --- tipo de letra ---
  textAlign(LEFT, CENTER);
  textSize(28);

  NodoRanking actual = ranking;
  int posicion = 1;

  while (actual != null)                          // mientras no pase al ultimo nodo
  {
    if (posicion == posicionNueva)
    {
      fill(255, 200, 0);                          // el puntaje de esta partida se resalta en amarillo
    }
    else
    {
      fill (255, 120);                            // sino en blanco opaco
    }
    float yFila = 220 + (posicion - 1) * 50;      // separacion de 50
    text(posicion + ")", 675, yFila);             // 1)
    text(actual.nombre, 730, yFila);              // ABC
    text(actual.puntos + " puntos", 820, yFila);  // 777 puntos

    actual = actual.siguiente;                    // siguiente nodo
    posicion++;                                   // próxima posicion
  }
}

// ------ ACEPTAR OPCION DE LA PANTALLA DE DERROTA ------
void aceptarOpcionFin()
{
  if (opcionFin == 0)             // REINICIAR: mismo personaje, desde 0
  {
    comenzarJuego();
  }
  else                            // MENÚ DE PERSONAJES
  {
    enFin = false;
    enMenu = true;
    puerto.write('M');            // avisa a Arduino y calcula el personaje a elegir
  }
}

// ================================== ATAQUES ===========================================
// ----------- ACTUALIZAR ATAQUES ------------
void actualizarAtaques() 
{
  contador++;                                      // suma en cada pasada

  // --- caso donde no hay ataque ---
  if (ataqueActual == -1)                          // descanso entre ataques
  {
    if (contador >= pausaAtaques) iniciarAtaque(); // espera los 25 frames entre ataques
    return;
  }
  
  // --- caso donde hay alguno de los ataques ---
  switch (ataqueActual)
  {
    case 0:
      actualizarHuesos();          // actualiza el de los huesos
      break;
  
    case 1:
      actualizarCruz();            // actualiza la cruz
      break;
  
    case 2:
      actualizarCuchillos();       // actualiza los cuchillos
      break;
    case 3:
      actualizarInterceptor();     // actualiza el ataque de cálculo numérico
      break;
  }
}

// --------- INICIAR ATAQUE -------------
void iniciarAtaque() 
{
  int nuevo = int(random(cantidadAtaques));   // sortea un tipo de ataque entre 0 y cantidadAtaques-1
  ataqueActual = nuevo;                       // define el actual
  contador = 0;                               // contador de pasadas a 0

  // --- cada ataque prepara lo suyo antes de empezar ---
  if (nuevo == 0) iniciarHuesos();
  if (nuevo == 2) iniciarCuchillos();
  if (nuevo == 3) iniciarIntercepcion();
}

// ----------------------------- ATAQUE 0: HUESOS ----------------------------------
// ------- 1. INICIAR HUESOS -------
void iniciarHuesos() 
{
  if (random(1) < 0.5) anguloHuesos = 0;     // 50/50 si es horizontal o vertical
  else anguloHuesos = radians(90);           //  pasa los 90 grados a radianes
}

// --------- 2. ACTUALIZAR HUESOS ----------
void actualizarHuesos() 
{
  boolean peligroso = (contador > avisoHuesos);   // en el aviso se ven transparentes y no hacen daño
  float fase = contador * velocidadOnda;          // el tiempo hace avanzar la onda

  if (peligroso) tint(255); else tint(90);        // si es peligroso se dibuja fuerte, sino gris apagado

  clip(limiteX, limiteY, tamCaja, tamCaja);       // para que los huesos solo se vean dentro de la caja (limita la zona de dibujo al cuadro blanco)

  // --- rotate dibuja todo igual, pero rotado ---
    pushMatrix();
      translate(width / 2, height / 2);           // el origen pasa al centro de la caja
      rotate(anguloHuesos);                       // rota los ejes (solo en el caso de 90 grados)
      translate(-width / 2, -height / 2);         // vuelve a la esquina superior izquierda 
  
      for (int i = 0; i < numHuesos; i++) 
      {
        int x = limiteX + i * anchoColumna + 5;                                      // posicion para dibujar en X
        float centro = height / 2 + amplitudHueso * sin(fase + i * desfaseOnda);     // centro del pasillo en esta columna
        int techo = int(centro - huecoHueso / 2);                                    // donde termina el hueso de arriba
        int piso = int(centro + huecoHueso / 2);                                     // donde empieza el hueso de abajo
  
        image(hueso, x, techo - largoHueso);                       // hueso de arriba
        image(hueso, x, piso);                                     // hueso de abajo
  
        if (peligroso) 
        {
          if (colisionHueso(x + ajusteHueso, techo - largoHueso, anchoHueso - 2 * ajusteHueso, largoHueso))  // verifica la colision en el hueso de arriba
          {              //  posHorizontal     posVertical            ancho                      alto
            reducirVida();                                                                                   // si hay, reduce vida
          } 
          if (colisionHueso(x + ajusteHueso, piso, anchoHueso - 2 * ajusteHueso, largoHueso))                // verifica la colision en el hueso de abajo
          {
            reducirVida();                                                                                   // si hay, reduce vida 
          }
        }
      }
    popMatrix();
  noClip();
  noTint();

  if (contador > avisoHuesos + duracionHuesos) terminarAtaque();           // termina el ataque
}

// ------ 3. COLISION HUESOS ------
boolean colisionHueso(float posHorizontal, float posVertical, float ancho, float alto)  
{
  // --- angulo 0 ---
  if (anguloHuesos == 0)
  {
    return colisionRect(posHorizontal, posVertical, ancho, alto);              // pasa los datos de la hitbox de cada hueso (compara si chocan a la vez que los va dibujando)
  }

  // --- angulo 90 ---
  float nuevoX = (width / 2) - (posVertical - (height / 2)) - alto;            // del centro horizontal, le resta la distancia vertical del centro al hueso y tambien su alto original
  float nuevoY = (height / 2) + (posHorizontal - (width / 2));                 // del centro vertical, le suma la distancia horizontal del hueso al centro
  return colisionRect(nuevoX, nuevoY, alto, ancho);                            // pasa los datos de la hitbox de cada hueso (intercambia ancho y alto)
}

// ------------------------------ ATAQUE 1: CRUZ (+) --------------------------------
// ------- 1. ACTUALIZAR CRUZ --------
void actualizarCruz() 
{
  if (contador < tiempoSeguimiento)                                          // la cruz sigue al jugador
  {
    cruzX = jugador.x;
    cruzY = jugador.y;
  }

  boolean disparando = (contador >= tiempoSeguimiento + tiempoBloqueo);      // antes de eso es solo aviso

  noStroke();

  pushMatrix();
    translate(cruzX, cruzY);                                                 // el origen pasa al centro de la cruz

    if (!disparando)                                                    // cuando persigue y queda quieta
    {
      if (contador < tiempoSeguimiento)
      {
        fill(120);                                                           // lineas grises mientras sigue al jugador
      }
      else
      {
        fill(255, 0, 0);                                                     // lineas rojas cuando se frena
      }
      rect(-2, -largoRayo, 4, largoRayo * 2);                                // línea vertical (el -2 porque su ancho es 4 y van 2 pixeles de cada lado)
      rect(-largoRayo, -2, largoRayo * 2, 4);                                // línea horizontal
    } 
    else                                                                // dispara
    {
      fill(255);
      rect(-anchoCruz / 2, -largoRayo, anchoCruz, largoRayo * 2);      // rayo vertical
      rect(-largoRayo, -anchoCruz / 2, largoRayo * 2, anchoCruz);      // rayo horizontal
    }
  popMatrix();

  if (disparando)                                                                           // verifica si hizo daño
  {                                                                                           
    if (colisionRect(cruzX - largoRayo, cruzY - anchoCruz / 2, largoRayo * 2, anchoCruz))   // rayo horizontal
    {
      reducirVida();
    }
    if (colisionRect(cruzX - anchoCruz / 2, cruzY - largoRayo, anchoCruz, largoRayo * 2))   // rayo vertical
    {
      reducirVida();
    }
  }

  if (contador >= tiempoSeguimiento + tiempoBloqueo + tiempoDisparo)               // termina el ataque
  {
  terminarAtaque();
  }
}

// ------------------------------- ATAQUE 2: CUCHILLOS ------------------------------
// ------- INICIA CUCHILLOS --------
void iniciarCuchillos() 
{
  ola = 0;
  nuevaOla();
}

// --- NUEVA OLEADA ---
void nuevaOla() 
{
  ladoOla = int(random(4));                   // elige uno de los 4 lados para disparar

  for (int i = 0; i < casillas; i++) 
  {
    patron[i] = 1;                            // todas las casillas con cuchillo
  }
  int hueco = int(random(casillas - 1));      // elige una random entre la cantidad de casillas
  patron[hueco] = 0;                          // pone una sin cuchillo
  patron[hueco + 1] = 0;                      // pone la siguiente sin cuchillo

  contador = 0;                               // contador de pasadas
}

// -------- ACTUALIZAR CUCHILLOS --------
void actualizarCuchillos() 
{
  boolean cayendo = (contador > esperaCuchillos);                         // false = aviso, true = hacen daño y se mueven
  int avance = 0;                                                         // cuánto recorrieron desde su lugar de salida
  if (cayendo) avance = (contador - esperaCuchillos) * velCuchillos;      // aumenta cada 10 pixeles por pasada

  int tamCasilla = tamCaja / casillas;                                    // divide el lado del cuadrado blanco en tamaños iguales de casillas
  int mitad = largoCuchillo / 2 + 10;                                     // sale justo afuera de la caja

  if (cayendo) tint(255); else tint(110);                                 // si ataca, totalmente visible, sino mas transparente

  // --- dibuja todos los cuchillos ---
  for (int i = 0; i < casillas; i++)
  {
    if (patron[i] == 1)                              // hay cuchillo 
    {
      int p = i * tamCasilla + tamCasilla / 2;            // centro de la casilla a lo largo del lado
      float cuchilloX = 0;                                // coordenada del centro X
      float cuchilloY = 0;                                // coordenada del centro Y
      float angulo = 0;                                   // se gira según el lado (el png original apunta hacia abajo)

      switch (ladoOla)
      {
        case 0:                                      // arriba: cae
          cuchilloX = limiteX + p;
          cuchilloY = limiteY - mitad + avance;
          angulo = 0;
          break;
      
        case 1:                                      // derecha: va hacia la izquierda
          cuchilloX = limiteX + tamCaja + mitad - avance;
          cuchilloY = limiteY + p;
          angulo = radians(90);
          break;
      
        case 2:                                      // abajo: sube
          cuchilloX = limiteX + p;
          cuchilloY = limiteY + tamCaja + mitad - avance;
          angulo = radians(180);
          break;
      
        case 3:                                     // izquierda: va hacia la derecha
          cuchilloX = limiteX - mitad + avance;
          cuchilloY = limiteY + p;
          angulo = radians(270);
          break;
      }
      
      // --- dibujo el cuchillo actual ---
      pushMatrix();
        translate(cuchilloX, cuchilloY);      // mover el origen
        rotate(angulo);                       // rotar los ejes
        imageMode(CENTER);                    // modo de imagen en el centro
        image(cuchillo, 0, 0);                // dibujar
        imageMode(CORNER);
      popMatrix();

      if (cayendo)
      {
        switch (ladoOla)
        {
          case 0:                                      // cuchillo vertical: alto = largo
          case 2:
            if (colisionRect(cuchilloX - hitAnchoCuch / 2, cuchilloY - hitLargoCuch / 2, hitAnchoCuch, hitLargoCuch))
            {
              reducirVida();
            }
            break;
      
          case 1:                                      // cuchillo horizontal: se intercambian ancho y largo
          case 3:
            if (colisionRect(cuchilloX - hitLargoCuch / 2, cuchilloY - hitAnchoCuch / 2, hitLargoCuch, hitAnchoCuch))
            {
              reducirVida();
            }
            break;
        }
      }
    }
  }
  noTint();

  if (avance > tamCaja + 2 * mitad)          // ya atravesaron toda la caja
  {
    ola++;
    if (ola >= olas) terminarAtaque();       // termina ataque
    else nuevaOla();                         // sino nueva oleada
  }
}

// ----------------------------- ATAQUE 3: BOLA DE FUEGO ----------------------------------
// -------- 1. INICIAR INTERCEPCION --------
void iniciarIntercepcion()
{
  esperaInterceptor = int(random(1,50));   // genera un entero entre 1 y 50 para el tiempo de aviso (es random para que sea más inesperado y es el mismo en las 3 pasadas)
  pasadaInterceptor = 0;                 // empieza en la primera pasada
  nuevaPasadaInterceptor();              // prepara la primera pasada
}

// -------- 2. NUEVA PASADA INTERCEPCION ---------
void nuevaPasadaInterceptor()
{
  ladoInterceptor = int(random(4));       // sortea uno de los cuatro lados

  // --- posición inicial de la bola (arranca alineada con el personaje, dentro de los límites del lado) ---
  if (ladoInterceptor == 0 || ladoInterceptor == 2)
  {
    posicionBorde = jugador.x;                                                    // si sale de arriba o abajo se mueve en X
    posicionBorde = constrain(posicionBorde, limiteX, limiteX + tamCaja);
  }
  else
  {
    posicionBorde = jugador.y;                                                    // si sale de los costados se mueve en Y
    posicionBorde = constrain(posicionBorde, limiteY, limiteY + tamCaja);
  }

  posicionFijada = posicionBorde;         // todavía no se fijó (se actualiza al empezar el ataque)
  avanceInterceptor = 0;                  // la bola empieza afuera del cuadro

  // --- guardar la posición inicial del jugador (para calcular el primer desplazamiento) ---
  jugadorAnteriorX = jugador.x;
  jugadorAnteriorY = jugador.y;

  velocidadJugadorX = 0;                  // sin velocidad estimada al comenzar
  velocidadJugadorY = 0;

  prediccionX = jugador.x;                // sin movimiento conocido, la predicción es la posición actual
  prediccionY = jugador.y;

  contador = 0;                           // contador de pasadas de esta bola (frames)
}

// ------- ACTUALIZAR INTERCEPCION ----------
void actualizarInterceptor()
{
  boolean atacando = (contador > esperaInterceptor);      // false = aviso (se mueve por el borde y predice), true = ya fue lanzada

  // =====================================================
  // 1. CALCULAR HACIA DÓNDE SE MUEVE EL PERSONAJE (solo durante el aviso)
  // =====================================================

  if (!atacando)
  {
    // Derivada numérica: cuánto se movió el personaje desde el frame anterior (píxeles por frame)
    velocidadJugadorX = jugador.x - jugadorAnteriorX;
    velocidadJugadorY = jugador.y - jugadorAnteriorY;

    // Tiempo aproximado que tardaría la bola de fuego en atravesar el cuadrado (en frames)
    int tiempoImpacto = tamCaja / velocidadInterceptor;

    // Predicción de la posición del jugador (extrapolación lineal: posición + velocidad * tiempo)
    prediccionX = jugador.x + velocidadJugadorX * tiempoImpacto;
    prediccionY = jugador.y + velocidadJugadorY * tiempoImpacto;

    // Limita la predicción al interior del cuadrado (el personaje no puede salir de él)
    prediccionX = constrain(prediccionX, limiteX + radioHitbox, limiteX + tamCaja - radioHitbox);
    prediccionY = constrain(prediccionY, limiteY + radioHitbox, limiteY + tamCaja - radioHitbox);

    // Guarda la posición actual para calcular el próximo desplazamiento
    jugadorAnteriorX = jugador.x;
    jugadorAnteriorY = jugador.y;

    // =====================================================
    // 2. MOVER LA BOLA POR EL BORDE (hacia la posición prevista)
    // =====================================================

    // El objetivo es la coordenada prevista que corresponde al lado (X si sale de arriba o abajo, Y si sale de los costados)
    if (ladoInterceptor == 0 || ladoInterceptor == 2)
    {
      posicionObjetivo = prediccionX;
    }
    else
    {
      posicionObjetivo = prediccionY;
    }

    // Se acerca al objetivo velocidadBorde píxeles por frame, sin detener el proceso de predicción
    if (posicionBorde < posicionObjetivo)
    {
      posicionBorde = posicionBorde + velocidadBorde;
     // if (posicionBorde > posicionObjetivo) posicionBorde = posicionObjetivo;     // no se pasa del objetivo
    }
    else if (posicionBorde > posicionObjetivo)
    {
      posicionBorde = posicionBorde - velocidadBorde;
     // if (posicionBorde < posicionObjetivo) posicionBorde = posicionObjetivo;     // no se pasa del objetivo
    }

    // --- limitar el desplazamiento según el lado (no se sale del borde del cuadrado) ---
    if (ladoInterceptor == 0 || ladoInterceptor == 2)
    {
      posicionBorde = constrain(posicionBorde, limiteX, limiteX + tamCaja);
    }
    else
    {
      posicionBorde = constrain(posicionBorde, limiteY, limiteY + tamCaja);
    }
  }

  // =====================================================
  // 3. FIJAR LA POSICIÓN Y AVANZAR LA BOLA DE FUEGO
  // =====================================================

  if (atacando)
  {
    if (contador == esperaInterceptor + 1)      // primer frame del ataque: se fija la posición y no se corrige más
    {
      posicionFijada = posicionBorde;
      avanceInterceptor = 0;
    }

    avanceInterceptor = avanceInterceptor + velocidadInterceptor;  // avanza en línea recta hacia el interior (píxeles por frame)
  }

  // =====================================================
  // 4. CALCULAR LA POSICIÓN DE LA BOLA DE FUEGO
  // =====================================================

  float bolaX = 0;                          // coordenada X del centro de la bola
  float bolaY = 0;                          // coordenada Y del centro de la bola
  float angulo = 0;                             // se gira según el lado (la imagen original apunta hacia abajo)

  int mitad = largoInterceptor / 2 + 10;        // distancia para que salga justo afuera del cuadro

  switch (ladoInterceptor)
  {
    case 0: // ARRIBA: baja
      if (atacando)                  // en el aviso sigue a la predicción, al atacar queda fija
      {
        bolaX = posicionFijada;
      }
      else
      {
        bolaX = posicionBorde;
      }
      bolaY = limiteY - mitad + avanceInterceptor;
      angulo = 0;
      break;

    case 1: // DERECHA: va hacia la izquierda
      bolaX = limiteX + tamCaja + mitad - avanceInterceptor;
      if (atacando)
      {
        bolaY = posicionFijada;
      }
      else
      {
        bolaY = posicionBorde;
      }
      angulo = radians(90);
      break;

    case 2: // ABAJO: sube
      if (atacando)
      {
        bolaX = posicionFijada;
      }
      else
      {
        bolaX = posicionBorde;
      }
      bolaY = limiteY + tamCaja + mitad - avanceInterceptor;
      angulo = radians(180);
      break;

    case 3: // IZQUIERDA: va hacia la derecha
      bolaX = limiteX - mitad + avanceInterceptor;
      if (atacando)
      {
        bolaY = posicionFijada;
      }
      else
      {
        bolaY = posicionBorde;
      }
      angulo = radians(270);
      break;
  }

  // =====================================================
  // 5. DIBUJAR EL AVISO (solo mientras no ataca)
  // =====================================================

  if (!atacando)
  {
    pushStyle();

      stroke(255, 0, 0);        // linea con bordes rojos
      strokeWeight(2);          //grosor de los bordes
      noFill();

      // Línea que indica por dónde va a pasar la bola de fuego
      if (ladoInterceptor == 0 || ladoInterceptor == 2)
      {
        line(posicionBorde, limiteY, posicionBorde, limiteY + tamCaja);    // linea que atraviesa toda la caja verticalmente
      }
      else
      {
        line(limiteX, posicionBorde, limiteX + tamCaja, posicionBorde);    // linea que atraviesa toda la caja horizontalmente
      }

      // Línea que representa el desplazamiento previsto del personaje (de su posición actual a la prevista)
      line(jugador.x, jugador.y, prediccionX, prediccionY);
      
      noStroke();

    popStyle();
  }

  // =====================================================
  // 6. DIBUJAR LA BOLA DE FUEGO
  // =====================================================

  if (atacando) boladefuego = bolaLanzada;     // imagen de la bola lanzada
  else boladefuego = bolaQuieta;               // imagen de la bola quieta durante el aviso

  pushMatrix();
    translate(bolaX, bolaY);                   // el origen pasa al centro de la bola
    rotate(angulo);                            // la gira según el lado de donde sale
    imageMode(CENTER);
    image(boladefuego, 0, 0);
    imageMode(CORNER);
  popMatrix();

  noTint();

  // =====================================================
  // 7. COMPROBAR COLISIÓN (solo cuando ya fue lanzada)
  // =====================================================

  if (atacando)
  {
    if (ladoInterceptor == 0 || ladoInterceptor == 2)       // bola vertical: alto = largo
    {
      if (colisionRect(bolaX - hitAnchoInterceptor / 2, bolaY - hitLargoInterceptor / 2, hitAnchoInterceptor, hitLargoInterceptor))
      {
        reducirVida();
      }
    }
    else                                                    // bola horizontal: se intercambian ancho y largo
    {
      if (colisionRect(bolaX - hitLargoInterceptor / 2, bolaY - hitAnchoInterceptor / 2, hitLargoInterceptor, hitAnchoInterceptor))
      {
        reducirVida();
      }
    }
  }

  // =====================================================
  // 8. TERMINAR LA PASADA O EL ATAQUE
  // =====================================================

  if (atacando && avanceInterceptor > tamCaja + 2 * mitad)  // la bola ya atravesó todo el cuadrado
  {
    pasadaInterceptor++;

    if (pasadaInterceptor >= pasadasInterceptor)            // hizo todas las pasadas
    {
      terminarAtaque();
    }
    else                                                    // si no, empieza otra pasada desde un lado nuevo
    {
      nuevaPasadaInterceptor();
    }
  }
}

// ------- VER SI HAY COLISION CON UN RECTÁNGULO -------
// Devuelve true si la hitbox del jugador toca el rectángulo.
boolean colisionRect(float posHorizontal, float posVertical, float ancho, float alto)
{
  // --- Bordes de la hitbox del jugador ---
  float jugadorIzq    = jugador.x - radioHitbox;
  float jugadorDer    = jugador.x + radioHitbox;
  float jugadorArriba = jugador.y - radioHitbox;
  float jugadorAbajo  = jugador.y + radioHitbox;

  // --- Bordes del ataque ---
  float rectIzq    = posHorizontal;
  float rectDer    = posHorizontal + ancho;
  float rectArriba = posVertical;
  float rectAbajo  = posVertical + alto;

  // --- Casos donde no se tocan ---
  if (jugadorDer <= rectIzq)      return false; // está a la izquierda
  if (jugadorIzq >= rectDer)      return false; // está a la derecha
  if (jugadorAbajo <= rectArriba) return false; // está arriba
  if (jugadorArriba >= rectAbajo) return false; // está abajo

  // --- si no se cumple ninguna, se tocan ---
  return true;
}

// -------- PERDER VIDA Y AVISAR A ARDUINO --------
void reducirVida()
{
  if (millis() > invulnerableHasta)                           // si ya pasó el tiempo de invulnerabilidad
  {
    jugador.vida = jugador.vida - 1;                          // resta vida

    // --- avisa a Arduino que se perdio una vida --- 
    puerto.write("V\n");                                     // inicia el efecto en arduino
    invulnerableHasta = millis() + tiempoRecuperacion;       // tiempo hasta que es invulnerable
  }
}

// ------ TERMINAR ATAQUE ------
void terminarAtaque() 
{
  ataqueActual = -1;      // vuelve al descanso
  contador = 0;           // contador de pasadas a 0
}
