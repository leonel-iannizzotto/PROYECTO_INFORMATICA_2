// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ VARIABLES ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
// =============================================================== PINES ======================================================================================
const int pinX = A1;             // lee los de Y en el joystick
const int pinY = A0;             // lee los de X en el joystick
const int pinDash = 3;
const int pinSeleccion = 2;
// =============================================================== CONSTANTES =================================================================================
const unsigned long PERIODO = 16;         // ms entre cada ciclo
const float VELOCIDAD = 4;                // píxeles que avanza el jugador por ciclo
const float FACTOR_DASH = 15;             // el dash mueve 15 veces el paso normal
const unsigned long ESPERA_DASH = 1000;   // ms de recarga del dash
const int ZONA_MUERTA = 80;               // del joystick (centro = 512) // evita pulsos accidentales
const float X_MIN = 370, X_MAX = 630;     // límites para dibujar al personaje en X
const float Y_MIN = 172, Y_MAX = 435;     // límites para dibujar al personaje en Y
const int N_PERSONAJES = 4;               // opciones del menú

// --- LEDs ---
const byte N_LEDS = 4;
const byte pinesLed[N_LEDS] = {4, 5, 6, 7};       // pines de salida del arduino
const unsigned long TIEMPO_RECUPERACION = 1500;   // ms de parpadeo tras un golpe (igual que tiempoRecuperacion en Processing)
const unsigned long PERIODO_PARPADEO = 100;       // ms encendido / ms apagado al parpadear

// --- MODOS (son la misma letra que manda Processing) ---
const char INTRO = 'I';    // intro (por defecto)
const char MENU = 'M';     // menú de personajes
const char JUEGO = 'J';    // juego
const char FIN = 'D';      // ranking y opciones de la derrota
const char NOMBRE = 'N';   // ingreso del nombre al perder
const char PAUSA = 'P';    // pausa
char modo = INTRO;

// ========================================================== ESTADO DE CADA COSA =========================================================================
// --- Jugador ---
boolean caminando = false; //                                                                 (MANDA A PROCESSING)
float x = 500;             // posicion del personaje para dibujar en X (arranca en el centro) (MANDA A PROCESSING)
float y = 300;             // posicion del personaje para dibujar en Y                        (MANDA A PROCESSING)
int direccionMirada = 1;   // 1 direccion normal y -1 direccion opuesta                       (MANDA A PROCESSING)
float movX = 0;            // -1 a 1
float movY = 0;            // -1 a 1

// --- Dash ---
unsigned long tiempoDash = 0;   // guarda en que tiempo pasó el ultimo dash
boolean dashAnterior = false;   // para que el dash se ejecute una sola vez por pulsación
unsigned long dashCarga = 0;    // cuanto lleva cargado el dash                               (MANDA A PROCESSING)
int dashEvento = 0;             // avisa a processing que hubo un dash y manda un 1           (MANDA A PROCESSING)
float anteriorX = 500;          // posición donde estaba antes del dash en X (para la estela) (MANDA A PROCESSING)
float anteriorY = 300;          // posición donde estaba antes del dash en Y                  (MANDA A PROCESSING)
int anteriorDireccion = 1;      // para donde miraba en ese momento                           (MANDA A PROCESSING)

// --- Menú ---
int seleccion = 0;                 // personaje elegido (0 a N_PERSONAJES-1)                          (MANDA A PROCESSING)
boolean joystickInclinado = false; // para mover una sola vez hasta que el joystick vuelva al centro

// --- Pantalla de derrota ---
int opcionFin = 0;                 // 0 = REINICIAR, 1 = MENÚ DE PERSONAJES                           (MANDA A PROCESSING)

// --- Ingreso de nombre ---
char nombre[4] = "AAA";                     // 3 letras + terminador                  (MANDA A PROCESSING)
int posicionNombre = 0;                     // letra que se está editando (0 a 2)     (MANDA A PROCESSING)
boolean xInclinado = false;                 // para mover una sola vez de posicion
boolean yInclinado = false;
unsigned long proximaRepeticion = 0;        // guarda el tiempo a partir de la cual la letra puede empezar a cambiar si se mantiene el joystick (ahora + 400) espera 400 ms presionado
boolean esperarCentro = false;              // al entrar, espera a que el joystick vuelva al centro

// --- Puntos: 1 segundo = 1 punto ---
int puntos = 0;                        // acumulador de puntos                           (MANDA A PROCESSING)
unsigned long inicioPartida = 0;       // guarda el momento en que empezó la partida

// --- Botón de selección ---
boolean seleccionAnterior = false;  // evita toques accidentales
int seleccionEvento = 0;            // variable bandera para enviar a Processing si se apretó el boton de seleccion   (MANDA A PROCESSING)

// --- Temporizadores ---
unsigned long ultimoCiclo = 0;      // marca cuando empezó el ultimo ciclo de lectura de muestras (para calcular el PERIODO)
unsigned long inicioPausa = 0;      // guarda el tiempo donde se pausó para restar ese tiempo a los puntos y a la recarga del dash y no sean valores erroneos

// Efectos de luces
const byte EFECTO_NINGUNO = 0;
const byte EFECTO_GOLPE = 1;       // parpadean los 4 LEDs mientras el jugador se recupera
const byte EFECTO_DERROTA = 2;     // juego de luces al perder
byte efectoLed = EFECTO_NINGUNO;
unsigned long inicioEfecto = 0;    // guarda el tiempo en que arrancó el efecto

// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ SETUP ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
void setup()
{
  pinMode(pinDash, INPUT_PULLUP);        // pin dash de entrada en pull-up
  pinMode(pinSeleccion, INPUT_PULLUP);   // pin de seleccion de entrada en pull-up
  for (int i = 0; i < N_LEDS; i++)
  {
    pinMode(pinesLed[i], OUTPUT);        // pines de leds en salida
    digitalWrite(pinesLed[i], LOW);      // por defecto en bajo
  }

  Serial.begin(115200);                  // velocidad de transmicion en bits por segundos // tiene que ser igual en Processing
}

// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ LOOP ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■
void loop()
{
  leerSerial();                           // lee el modo en el que está processing

  unsigned long ahora = millis(); 

  if (ahora - ultimoCiclo >= PERIODO)     // ocurre 1 vez cada 16ms (no satura el puerto serial)
  {
    ultimoCiclo = ahora;                  // nuevo tiempo

    // -------- LEER ENTRADAS --------
    int joyX = analogRead(pinX);                          // lectura del eje X físico
    int joyY = analogRead(pinY);                          // lectura del eje Y físico
    boolean dash = !digitalRead(pinDash);                 // lectura del boton fisico
    boolean botonSeleccion = !digitalRead(pinSeleccion);  // lectura de del boton fisico

    // -------- BOTON DE SELECCION (evento de una sola vez) --------
    if (botonSeleccion && !seleccionAnterior)
    {
      seleccionEvento = 1;                                // variable bandera para avisar a Processing que se apretó el boton
    }
    seleccionAnterior = botonSeleccion;

    // -------- CALCULOS SEGUN EL MODO --------
    switch (modo)
    {
      case MENU:
        actualizarMenu(joyX);                          // le pasa la lectura del eje X
        break;
    
      case JUEGO:
        calcularDireccion(joyX, joyY);                 // calcula para despues pasarlo a processing
        moverJugador(dash, ahora);                     // calcula para despues pasarlo a processing
        puntos = (ahora - inicioPartida) / 1000;       // segundos que lleva vivo (pasa de milisegundos a segundos)
        break;
    
      case NOMBRE:
        caminando = false;                             // deja de animar el personaje
        actualizarNombre(joyX, joyY, ahora);           // pasa ahora para controlar el scroll continuo de las letras en el eje Y
        break;
    
      case FIN:
        caminando = false;                             // el jugador queda congelado (no se mueve ni hace dash)
        actualizarFin(joyY);
        break;
    }

    // -------- DASH (cuánto lleva cargado) --------
    dashCarga = ahora - tiempoDash;                      // caunto tiempo pasó del ultimo dash
    if (dashCarga > ESPERA_DASH)
    {
      dashCarga = ESPERA_DASH;                           // si ya se cargó, lo mantiene en 1000
    }

    enviarDatos();                                     // va enviando el dato para que Processing pueda dibujar
    dashEvento = 0;                                    // reinicia la variable de evento del dash
   
    seleccionEvento = 0;                               // reinicia la variable que indica si el boton de selección se presionó 
  }

  actualizarLeds();
}

// ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ FUNCIONES ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■

// ------ LEER SERIAL ------
void leerSerial()
{
  while (Serial.available() > 0)         // mientras tenga datos para leer (devuelve la cantidad de bytes que llegaron por el puerto serie)
  {
    char dato = Serial.read();

    switch (dato)
    {
      case 'V':                          // PERDIÓ UNA VIDA
        iniciarEfecto(EFECTO_GOLPE);
        break;
        
      case 'P':                          // PAUSA
        if (modo == JUEGO)
        {
          modo = PAUSA;
          inicioPausa = millis();
        }
        break;

      case 'R':                          // REANUDAR (se corren los relojes lo que duró la pausa)
        if (modo == PAUSA)
        {
          unsigned long duracion = millis() - inicioPausa;   // calcula la duracion de la pausa
          modo = JUEGO;
          inicioPartida = inicioPartida + duracion;         // mueve el punto de partida de los puntos lo que duró la pausa
          tiempoDash = tiempoDash + duracion;               // mueve el tiempo de partida del dash para despausar en el mismo instante
        }
        break;

      case 'I':                          // INTRO
        modo = INTRO;
        break;

      case 'M':                          // MENÚ
        modo = MENU;
        joystickInclinado = true;   // para evitar que al volver al menú se mueva el personaje
        break;

      case 'N':                          // DERROTA: se escribe el nombre
        modo = NOMBRE;
        iniciarEfecto(EFECTO_DERROTA);     // juego de luces
        strcpy(nombre, "AAA");             // letras iniciales
        posicionNombre = 0;                // posicionado en la primer letra
        esperarCentro = true;              // ignora el movimiento del joystick del juego hasta que vuelva al centro
        caminando = false;                 // deja de animar al personaje
        break;

      case 'D':                          // DERROTA: ranking y opciones
        modo = FIN;
        opcionFin = 0;        // opciones del menú
        caminando = false;    // no anima la personaje 
        break;

      case 'J':                          // JUEGO: establece todos los valores
        modo = JUEGO;
        apagarEfecto();                           // apaga cualquier efecto que pueda tener de luces
        x = 500;                                  // posicion inicial X
        y = 300;                                  // posicion inicial Y
        direccionMirada = 1;                      // empieza mirando a la derecha
        caminando = false;                        // arranca quieto
        anteriorX = x;                            // datos del dash
        anteriorY = y;                            // datos del dash
        anteriorDireccion = direccionMirada;      // datos del dash
        puntos = 0;                               // puntos a 0
        inicioPartida = millis();                 // tiempo de millis cuando arrancó
        dashAnterior = true;                      // si el boton del dash está apretado al inicial, no hace dash
        tiempoDash = millis() - ESPERA_DASH;      // como si ya estuviera cargado (para no dibujar la barra al inicio)
        break;
    }
  }
}

// ------ ACTUALIZAR MENÚ ------
void actualizarMenu(int joyX)
{
  int direccion = 0;

  if (joyX < 300)         // hacia la derecha
  {
    direccion = 1;
  }
  else if (joyX > 700)    // hacia la izquierda
  {
    direccion = -1;
  }

  if (direccion != 0 && !joystickInclinado)     // Solo cambia una vez hasta que el joystick vuelva al centro
  {
    seleccion = seleccion + direccion;          // cambia el numero de personaje

    if (seleccion < 0)                          // si llegó al limite izquierdo pasa al ultimo
    {
      seleccion = N_PERSONAJES - 1;
    }
    if (seleccion >= N_PERSONAJES)              // si llegó al limite derecho pasa al primero
    {
      seleccion = 0;
    }
  }

  if (direccion != 0) 
  {
    joystickInclinado = true;                   // si hay o hubo movimiento
  }
  else
  {
    joystickInclinado = false;                  // si no hay o dejó de haber movimiento
  }
}

// ------ CALCULAR DIRECCION DEL JOYSTICK ------
void calcularDireccion(int joyX, int joyY)
{
  movX = -((joyX - 512) / 512.0);           // lo niega porque es 1023 hacia la izquierda y 0 a la derecha (obtienen valores entre -1 y 1 con 0 en el centro)
  movY = (joyY - 512) / 512.0;              // no lo niega porque es 0 hacia arriba y 1023 para abajo, igual que Processing

  // --- Zona muerta ---
  if (abs(joyX - 512) < ZONA_MUERTA)        // exluye valores entre 432 y 592 y evita movimientos involuntarios
  {
    movX = 0;
  }
  if (abs(joyY - 512) < ZONA_MUERTA)        // exluye valores entre 432 y 592 y evita movimientos involuntarios
  {
    movY = 0;
  }

  // --- Hacia dónde mira el personaje ---
  if (movX > 0)
  {
    direccionMirada = 1;
  }
  if (movX < 0)
  {
    direccionMirada = -1;
  }

  // --- ver si está caminando para animar ---
  if (movX != 0 || movY != 0)
  {
    caminando = true;
  }
  else
  {
    caminando = false;
  }
}

// ------ MOVER AL JUGADOR CON DASH ------
void moverJugador(boolean dash, unsigned long ahora)
{
  if (dash && !dashAnterior && ahora - tiempoDash >= ESPERA_DASH)
  {
    //--- Guarda la posición y dirección para la estela ---
    anteriorX = x;
    anteriorY = y;
    anteriorDireccion = direccionMirada;

    // Ejecuta el dash
    mover(movX * FACTOR_DASH, movY * FACTOR_DASH);   // pasa los datos a la funcion mover escalado por el factor dash
    tiempoDash = ahora;
    dashEvento = 1;                                  // le informa a Processing que se hizo un dash
  }
  else
  {
    mover(movX, movY);                               // si no hay dash, pasa los datos normal
  }
  dashAnterior = dash;
}

// ------ MOVER AL JUGADOR (con límites) ------
void mover(float mx, float my)       // se usa mx en vez de movX para no modificar su valor sin escalar
{
  x = x + mx * VELOCIDAD;            // nueva posicion para dibujar
  y = y + my * VELOCIDAD;            // nueva posicion para dibujar

  x = constrain(x, X_MIN, X_MAX);    // mantiene al personaje en los límites del cuadro
  y = constrain(y, Y_MIN, Y_MAX);    // mantiene al personaje en los límites del cuadro
}

// ------ ACTUALIZAR NOMBRE ------
void actualizarNombre(int joyX, int joyY, unsigned long ahora)
{
  // --- Dirección horizontal ---
  int dirX = 0;
  if (joyX < 300)          // hacia la derecha
  {
    dirX = 1;              // mueve una posicion hacia +x
  }
  else if (joyX > 700)     // hacia la izquierda
  {
    dirX = -1;             // mueve una posicion hacia -x
  }

  // --- Dirección vertical ---
  int dirY = 0;
  if (joyY < 300)          // hacia arriba
  {
    dirY = 1;              // suma una letra
  }
  else if (joyY > 700)     // hacia abajo
  {
    dirY = -1;             // resta una letra
  }

  // --- Estado de la inclinacion ---
  if (esperarCentro)                    // si venía inclinado del juego, no hace nada hasta que vuelva al centro
  {
    if (dirX == 0 && dirY == 0)         // vuelve al centro
    {
      esperarCentro = false;
    }
  
    if (dirX != 0)                      // detecta inclinacion en X
    {
      xInclinado = true;
    }
    else
    {
      xInclinado = false;
    }
  
    if (dirY != 0)                      // detecta inclinacion en Y
    {
      yInclinado = true;
    }
    else
    {
      yInclinado = false;
    }
    return;
  }

  // --- Cambios en la letra---
  if (dirX != 0 && !xInclinado)                                      // Horizontal: una vez por inclinación
  {
    posicionNombre = constrain(posicionNombre + dirX, 0, 2);         // lo mantiene entre 0 y 2
  }
  if (dirX != 0)
  {
    xInclinado = true;
  }
  else
  {
    xInclinado = false;
  }
  
  if (dirY != 0 && !yInclinado)                                      // Vertical: una vez por inclinación, en la próxima pasada no se repite porque yInclinado = true
  {
    cambiarLetra(dirY);
    proximaRepeticion = ahora + 400;                                 // determina el tiempo donde, si sigue mantenido, empieza a cambiar rápido
  }
  else if (dirY != 0 && ahora >= proximaRepeticion)                  // debe pasar primero por la anterior para que pueda pasar por acá
  {
    cambiarLetra(dirY);
    proximaRepeticion = ahora + 120;                                 // determina el próximo tiempo y cambia de letra cada 120ms de forma rápida
  }
  if (dirY != 0)
  {
    yInclinado = true;
  }
  else
  {
    yInclinado = false;
  }
}

// ------ CAMBIAR LA LETRA ------
void cambiarLetra(int dir)
{
  char letra = nombre[posicionNombre] + dir;       // a la letra en esa posicion le suma o resta 1 y pasa a la próxima por el código ASCII

  if (letra > 'Z')                                 // caso donde vuelve a la primera
  {
    letra = 'A';
  }
  if (letra < 'A')                                 // caso donde pasa a la última
  {
    letra = 'Z';
  }

  nombre[posicionNombre] = letra;                  // la reemplaza
}

// ------ ACTUALIZAR FIN (elegir una opcion) ------
void actualizarFin(int joyY)
{
  if (joyY < 300)          // hacia arriba
  {
    opcionFin = 0;         // se para en REINICIAR
  }
  else if (joyY > 700)     // hacia abajo
  {
    opcionFin = 1;         // se para en MENÚ DE PERSONAJES
  }
}

// ------ ENVIAR DATOS A PROCESSING ------
// Formato: x,y,direccion,caminando,dashEvento,dashCarga,anteriorX,anteriorY,anteriorDireccion,seleccion,seleccionEvento,opcionFin,puntos,nombre,posicionNombre
void enviarDatos()
{
  Serial.print((int) x);                 // posicion para dibujar en X
  Serial.print(",");
  Serial.print((int) y);                 // posicion para dibujar en Y
  Serial.print(",");
  Serial.print(direccionMirada);         // para que lado debe mirar la imagen
  Serial.print(",");
  if (caminando)
  {
    Serial.print(1);                     // caso donde camina
  }
  else
  {
    Serial.print(0);                     // caso donde no camina
  }
  Serial.print(",");
  Serial.print(dashEvento);              // si hay o no dash
  Serial.print(",");
  Serial.print(dashCarga);               // tiempo que se va cargando
  Serial.print(",");
  Serial.print((int) anteriorX);         // posicion de la estela del dash X
  Serial.print(",");
  Serial.print((int) anteriorY);         // posicion de la estela del dash Y
  Serial.print(",");
  Serial.print(anteriorDireccion);       // hacia donde miraba de la estela del dash
  Serial.print(",");
  Serial.print(seleccion);               // indica qué personaje está seleccionado actualmente en el menú
  Serial.print(",");
  Serial.print(seleccionEvento);         // indica si se presionó o no el boton de seleccion 
  Serial.print(",");
  Serial.print(opcionFin);               // manda en cual opcion está el menú del final
  Serial.print(",");
  Serial.print(puntos);                  // cuantos puntos lleva acumulados
  Serial.print(",");
  Serial.print(nombre);                  // las 3 letras del nombre
  Serial.print(",");
  Serial.println(posicionNombre);        // posicion de la letra que puede editar //Serial.println() envía el dato y agrega un salto de línea (\r\n) al final.
}

// ============================== LUCES ==============================

// ------ INICIAR EFECTO ------
void iniciarEfecto(byte efecto)
{
  efectoLed = efecto;                // pone efectoLed en el efecto que le llegó
  inicioEfecto = millis();           // instante donde inició el efecto
}

// ------ ACTUALIZAR LEDS ------
void actualizarLeds()
{
  unsigned long t = millis() - inicioEfecto;                         // tiempo transcurrido desde que comenzo el efecto

  switch (efectoLed)
  {
    case EFECTO_NINGUNO:                                             // --- sin efecto ---
      break;

    case EFECTO_GOLPE:                                               // --- efecto golpe ---

      if (t >= TIEMPO_RECUPERACION)
      {
        apagarEfecto();                                              // termino la recuperacion (se apagan)
      }
      else
      {
        if ((t / PERIODO_PARPADEO) % 2 == 0)                         // el resto varia entre 0 y 1 (prende y apaga durante el efecto)
        {
          ponerLeds(true);                                           // enciende los leds durante 100ms
        }
        else
        {
          ponerLeds(false);                                          // apaga los leds durante 100ms
        }
      }

      break;

    case EFECTO_DERROTA:                                             // --- efecto derrota ---

      if (t < 3600)                                                  // mientras este dentro de los 3600 ms
      {
        const byte recorrido[6] = {0, 1, 2, 3, 2, 1};                // orden en el que se encienden los leds

        byte posicion = recorrido[(t / 100) % 6];                    // (t / 100) calcula cada intervalo de 100 ms y % 6 obtiene una posicion del recorrido

        for (int i = 0; i < N_LEDS; i++)
        {
          if (i == posicion)
          {
            digitalWrite(pinesLed[i], HIGH);                         // es el LED de la posicion actual (entre 0 y 3), se prende
          }
          else
          {
            digitalWrite(pinesLed[i], LOW);                          // los demas se apagan
          }
        }
      }
      else
      {
        apagarEfecto();                                              // termino el efecto de derrota (se apagan los leds)
      }

      break;
  }
}

// ------ PRENDER O APAGAR LOS 4 LEDS ------
void ponerLeds(boolean encendido)
{
  for (int i = 0; i < N_LEDS; i++)                // pasa por lo 4 leds
  {
    if (encendido)
    {
      digitalWrite(pinesLed[i], HIGH);            // prende los 4
    }
    else
    {
      digitalWrite(pinesLed[i], LOW);             // apaga los 4
    }
  }
}

// ------ CORTAR EL EFECTO Y APAGAR TODO ------
void apagarEfecto()
{
  efectoLed = EFECTO_NINGUNO;
  ponerLeds(false);                               // apagar leds
}
