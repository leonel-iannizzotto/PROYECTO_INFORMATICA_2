// =============================================================== PINES ======================================================================================
const int pinX = A1;
const int pinY = A0;
const int pinDash = 3;
const int pinSeleccion = 2;

// =============================================================== CONSTANTES =================================================================================
const unsigned long PERIODO = 16; // ms entre cada ciclo (≈ 60 veces por segundo, igual que draw() en Processing)
const float VELOCIDAD = 4; // píxeles que avanza el jugador por ciclo
const float FACTOR_DASH = 15; // el dash mueve 15 veces el paso normal
const unsigned long ESPERA_DASH = 1000; // ms de recarga del dash
const int ZONA_MUERTA = 80; // del joystick (centro = 512)
const float X_MIN = 370, X_MAX = 630; // límites del cuadro blanco
const float Y_MIN = 172, Y_MAX = 435;
const int N_PERSONAJES = 4; // opciones del menú

// LEDs (4 LEDs, cada uno con su resistencia a GND)
const byte N_LEDS = 4;
const byte pinesLed[N_LEDS] = {4, 5, 6, 7};
const unsigned long TIEMPO_RECUPERACION = 1500; // ms de parpadeo tras un golpe (igual que tiempoRecuperacion en Processing)
const unsigned long PERIODO_PARPADEO = 100; // ms encendido / ms apagado al parpadear

// Modos: los cambia Processing con un caracter
const byte INTRO = 0; // 'I' (por defecto)
const byte MENU = 1; // 'M'
const byte JUEGO = 2; // 'G'
const byte FIN = 3; // 'F' (ranking y opciones de la derrota)
const byte NOMBRE = 4; // 'N' (ingreso del nombre al perder)
const byte PAUSA = 5; // 'P' (pausa) y 'R' (reanudar)
byte modo = INTRO;

// =============================================================== ESTADO =====================================================================================
// Jugador
float x = 500;
float y = 300;
int direccionMirada = 1; // 1 o -1 (para voltear la imagen)
bool caminando = false;
float movX = 0; // -1 a 1
float movY = 0;

// Dash
unsigned long tiempoDash = 0; // cuándo fue el último dash
bool dashAnterior = false; // para que el dash se ejecute una sola vez por pulsación
int dashEvento = 0; // 1 durante un solo envío cuando se hizo un dash
float anteriorX = 500; // posición donde estaba antes del dash (para la estela)
float anteriorY = 300;
int anteriorDireccion = 1;

// Menú
int seleccion = 0; // personaje elegido (0 a N_PERSONAJES-1)
int estadoMenuJoystick = 0; // para mover una sola vez hasta que el joystick vuelva al centro

// Pantalla de derrota
int opcionFin = 0; // 0 = REINICIAR, 1 = MENÚ DE PERSONAJES

// Ingreso de nombre
char nombre[4] = "AAA"; // 3 letras + terminador
int posicionNombre = 0; // letra que se está editando (0 a 2)
int estadoNombreX = 0; // para mover una sola vez por inclinación
int estadoNombreY = 0;
unsigned long proximaRepeticion = 0; // si se mantiene el joystick vertical, la letra sigue cambiando
bool esperarCentro = false; // al entrar, espera a que el joystick vuelva al centro

// Puntos: 1 segundo sobrevivido = 1 punto
int puntos = 0;
unsigned long inicioPartida = 0;

// Botón de selección
bool seleccionAnterior = false;
int seleccionEvento = 0; // 1 durante un solo envío cuando se presionó

// Temporizadores
unsigned long ultimoCiclo = 0;
unsigned long inicioPausa = 0;

// Efectos de luces
const byte EFECTO_NINGUNO = 0;
const byte EFECTO_GOLPE = 1; // parpadean los 4 LEDs mientras el jugador se recupera
const byte EFECTO_DERROTA = 2; // juego de luces al perder
byte efectoLed = EFECTO_NINGUNO;
unsigned long inicioEfecto = 0;

// =============================================================== SETUP ======================================================================================
void setup()
{
  pinMode(pinDash, INPUT_PULLUP);
  pinMode(pinSeleccion, INPUT_PULLUP);
  for (int i = 0; i < N_LEDS; i++)
  {
    pinMode(pinesLed[i], OUTPUT);
    digitalWrite(pinesLed[i], LOW);
  }

  Serial.begin(115200); // tiene que ser igual en Processing
}

// =============================================================== LOOP =======================================================================================
void loop()
{
  leerSerial();

  unsigned long ahora = millis();

  if (ahora - ultimoCiclo >= PERIODO)
  {
    ultimoCiclo = ahora;

    // -------- LEER ENTRADAS --------
    int joyX = analogRead(pinX);
    int joyY = analogRead(pinY);
    bool dash = !digitalRead(pinDash);
    bool botonSeleccion = !digitalRead(pinSeleccion);

    // -------- BOTON DE SELECCION (evento de una sola vez) --------
    if (botonSeleccion && !seleccionAnterior)
    {
      seleccionEvento = 1;
    }
    seleccionAnterior = botonSeleccion;

    // -------- CALCULOS SEGUN EL MODO --------
    if (modo == MENU)
    {
      actualizarMenu(joyX);
    }
    else if (modo == JUEGO)
    {
      calcularDireccion(joyX, joyY);
      moverJugador(dash, ahora);
      puntos = (ahora - inicioPartida) / 1000; // segundos que lleva vivo (en FIN queda congelado)
    }
    else if (modo == NOMBRE)
    {
      caminando = false;
      actualizarNombre(joyX, joyY, ahora);
    }
    else if (modo == FIN)
    {
      // el jugador queda congelado: no se mueve ni hace dash
      caminando = false;
      actualizarFin(joyY);
    }

    // -------- DASH: cuánto lleva cargado (0 a ESPERA_DASH) --------
    unsigned long cargado = ahora - tiempoDash;
    if (cargado > ESPERA_DASH)
    {
      cargado = ESPERA_DASH;
    }

    enviarDatos((int)cargado);

    // los eventos se envían una sola vez
    dashEvento = 0;
    seleccionEvento = 0;
  }

  actualizarLeds();
}

// =============================================================== FUNCIONES ==================================================================================

// ------ CALCULAR DIRECCION DEL JOYSTICK ------
void calcularDireccion(int joyX, int joyY)
{
  movX = -((joyX - 512) / 512.0);
  movY = (joyY - 512) / 512.0;

  // Zona muerta
  if (abs(joyX - 512) < ZONA_MUERTA)
  {
    movX = 0;
  }
  if (abs(joyY - 512) < ZONA_MUERTA)
  {
    movY = 0;
  }

  // Hacia dónde mira el personaje
  if (movX > 0)
  {
    direccionMirada = -1;
  }
  if (movX < 0)
  {
    direccionMirada = 1;
  }

  caminando = (movX != 0 || movY != 0);
}

// ------ MOVER AL JUGADOR (con límites) ------
void mover(float mx, float my)
{
  x += mx * VELOCIDAD;
  y += my * VELOCIDAD;

  x = constrain(x, X_MIN, X_MAX);
  y = constrain(y, Y_MIN, Y_MAX);
}

// ------ MOVER AL JUGADOR CON DASH ------
void moverJugador(bool dash, unsigned long ahora)
{
  if (dash && !dashAnterior && ahora - tiempoDash >= ESPERA_DASH)
  {
    // Guarda la posición y dirección para la estela
    anteriorX = x;
    anteriorY = y;
    anteriorDireccion = direccionMirada;

    // Ejecuta el dash
    mover(movX * FACTOR_DASH, movY * FACTOR_DASH);
    tiempoDash = ahora;
    dashEvento = 1;
  }
  else
  {
    mover(movX, movY);
  }
  dashAnterior = dash;
}

// ------ MOVER SELECCION EN EL MENU ------
void actualizarMenu(int joyX)
{
  int direccion = 0;

  if (joyX < 300)
  {
    direccion = 1;
  }
  else if (joyX > 700)
  {
    direccion = -1;
  }

  // Solo cambia una vez hasta que el joystick vuelva al centro
  if (direccion != 0 && estadoMenuJoystick == 0)
  {
    seleccion = seleccion + direccion;

    if (seleccion < 0)
    {
      seleccion = N_PERSONAJES - 1;
    }
    if (seleccion >= N_PERSONAJES)
    {
      seleccion = 0;
    }
  }

  estadoMenuJoystick = direccion;
}

// ------ CAMBIAR LA LETRA QUE SE ESTA EDITANDO (A-Z, da la vuelta) ------
void cambiarLetra(int dir)
{
  char letra = nombre[posicionNombre] + dir;

  if (letra > 'Z')
  {
    letra = 'A';
  }
  if (letra < 'A')
  {
    letra = 'Z';
  }

  nombre[posicionNombre] = letra;
}

// ------ INGRESO DE NOMBRE: vertical cambia la letra, horizontal cambia la posición ------
void actualizarNombre(int joyX, int joyY, unsigned long ahora)
{
  // Dirección horizontal: izquierda = -1, derecha = 1
  int dirX = 0;
  if (joyX < 300)
  {
    dirX = 1;
  }
  else if (joyX > 700)
  {
    dirX = -1;
  }

  // Dirección vertical: arriba = letra siguiente (+1), abajo = letra anterior (-1)
  int dirY = 0;
  if (joyY < 300)
  {
    dirY = 1;
  }
  else if (joyY > 700)
  {
    dirY = -1;
  }

  // Si venía inclinado del juego, no hace nada hasta que vuelva al centro
  if (esperarCentro)
  {
    if (dirX == 0 && dirY == 0)
    {
      esperarCentro = false;
    }
    estadoNombreX = dirX;
    estadoNombreY = dirY;
    return;
  }

  // Horizontal: una vez por inclinación
  if (dirX != 0 && estadoNombreX == 0)
  {
    posicionNombre = constrain(posicionNombre + dirX, 0, 2);
  }
  estadoNombreX = dirX;

  // Vertical: una vez por inclinación, y se repite si se mantiene inclinado
  if (dirY != 0 && dirY != estadoNombreY)
  {
    cambiarLetra(dirY);
    proximaRepeticion = ahora + 400;
  }
  else if (dirY != 0 && ahora >= proximaRepeticion)
  {
    cambiarLetra(dirY);
    proximaRepeticion = ahora + 120;
  }
  estadoNombreY = dirY;
}

// ------ ELEGIR OPCION EN LA PANTALLA DE DERROTA ------
void actualizarFin(int joyY)
{
  if (joyY < 300)          // joystick hacia arriba
  {
    opcionFin = 0;         // REINICIAR
  }
  else if (joyY > 700)     // joystick hacia abajo
  {
    opcionFin = 1;         // MENÚ DE PERSONAJES
  }
}

// ------ ENVIAR DATOS A PROCESSING ------
// Formato: x,y,direccion,caminando,dashEvento,dashCarga,anteriorX,anteriorY,anteriorDireccion,seleccion,seleccionEvento,opcionFin,puntos,nombre,posicionNombre
void enviarDatos(int dashCarga)
{
  Serial.print((int)(x + 0.5));
  Serial.print(",");
  Serial.print((int)(y + 0.5));
  Serial.print(",");
  Serial.print(direccionMirada);
  Serial.print(",");
  Serial.print(caminando ? 1 : 0);
  Serial.print(",");
  Serial.print(dashEvento);
  Serial.print(",");
  Serial.print(dashCarga);
  Serial.print(",");
  Serial.print((int)(anteriorX + 0.5));
  Serial.print(",");
  Serial.print((int)(anteriorY + 0.5));
  Serial.print(",");
  Serial.print(anteriorDireccion);
  Serial.print(",");
  Serial.print(seleccion);
  Serial.print(",");
  Serial.print(seleccionEvento);
  Serial.print(",");
  Serial.print(opcionFin);
  Serial.print(",");
  Serial.print(puntos);
  Serial.print(",");
  Serial.print(nombre);
  Serial.print(",");
  Serial.println(posicionNombre);
}

// ------ RECIBIR ORDENES DE PROCESSING ------
void leerSerial()
{
  while (Serial.available() > 0)
  {
    char dato = Serial.read();

    if (dato == 'L') // se perdió una vida: parpadean los LEDs mientras se recupera
    {
      iniciarEfecto(EFECTO_GOLPE);
    }
    else if (dato == 'P') // pausa
    {
      if (modo == JUEGO)
      {
        modo = PAUSA;
        inicioPausa = millis();
        ponerLeds(false);
      }
    }
    else if (dato == 'R') // reanudar: se corren los relojes lo que duró la pausa
    {
      if (modo == PAUSA)
      {
        unsigned long duracion = millis() - inicioPausa;
        modo = JUEGO;
        inicioPartida += duracion; // los puntos no cuentan la pausa
        tiempoDash += duracion; // la recarga del dash tampoco
        inicioEfecto += duracion; // ni el parpadeo de recuperación
        dashAnterior = !digitalRead(pinDash); // si el botón sigue apretado, no hace dash
      }
    }
    else if (dato == 'I') // intro
    {
      modo = INTRO;
    }
    else if (dato == 'M') // menú
    {
      modo = MENU;
      apagarEfecto();
      estadoMenuJoystick = 1; // evita que un joystick ya inclinado mueva la selección apenas entra
    }
    else if (dato == 'N') // perdió: se escribe el nombre
    {
      modo = NOMBRE;
      iniciarEfecto(EFECTO_DERROTA); // juego de luces al perder
      strcpy(nombre, "AAA");
      posicionNombre = 0;
      esperarCentro = true;
      caminando = false;
    }
    else if (dato == 'F') // derrota: se congela todo y arranca en REINICIAR
    {
      modo = FIN;
      opcionFin = 0;
      caminando = false;
    }
    else if (dato == 'G') // juego: arranca desde el centro y con el dash cargado
    {
      modo = JUEGO;
      apagarEfecto();
      x = 500;
      y = 300;
      direccionMirada = 1;
      caminando = false;
      anteriorX = x;
      anteriorY = y;
      anteriorDireccion = direccionMirada;
      puntos = 0;
      inicioPartida = millis();
      dashAnterior = true; // no cuenta la pulsación que ya estaba
      tiempoDash = millis() - ESPERA_DASH;
    }
  }
}

// ============================== LUCES ==============================

// ------ PRENDER O APAGAR LOS 4 LEDS ------
void ponerLeds(bool encendido)
{
  for (int i = 0; i < N_LEDS; i++)
  {
    digitalWrite(pinesLed[i], encendido ? HIGH : LOW);
  }
}

// ------ ARRANCAR UN EFECTO ------
void iniciarEfecto(byte efecto)
{
  efectoLed = efecto;
  inicioEfecto = millis();
}

// ------ CORTAR EL EFECTO Y APAGAR TODO ------
void apagarEfecto()
{
  efectoLed = EFECTO_NINGUNO;
  ponerLeds(false);
}

// ------ ACTUALIZAR LAS LUCES (se llama en cada vuelta del loop) ------
void actualizarLeds()
{
  if (efectoLed == EFECTO_NINGUNO || modo == PAUSA)
  {
    return;
  }

  unsigned long t = millis() - inicioEfecto;

  if (efectoLed == EFECTO_GOLPE)
  {
    if (t >= TIEMPO_RECUPERACION)
    {
      apagarEfecto(); // terminó la recuperación: se apagan
    }
    else
    {
      ponerLeds((t / PERIODO_PARPADEO) % 2 == 0); // los 4 parpadean juntos
    }
  }
  else if (efectoLed == EFECTO_DERROTA)
  {
    if (t < 1600)
    {
      // un LED que va y viene: 0, 1, 2, 3, 2, 1, 0...
      const byte recorrido[6] = {0, 1, 2, 3, 2, 1};
      byte posicion = recorrido[(t / 100) % 6];

      for (int i = 0; i < N_LEDS; i++)
      {
        digitalWrite(pinesLed[i], i == posicion ? HIGH : LOW);
      }
    }
    else if (t < 2400)
    {
      ponerLeds(((t - 1600) / 100) % 2 == 0); // al final parpadean los 4
    }
    else
    {
      apagarEfecto();
    }
  }
}
