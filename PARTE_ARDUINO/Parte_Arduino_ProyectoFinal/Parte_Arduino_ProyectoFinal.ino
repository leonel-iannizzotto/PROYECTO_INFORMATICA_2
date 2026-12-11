// =============================================================== PINES ======================================================================================
const int pinX = A0;
const int pinY = A1;
const int pinDash = 2;
const int pinSeleccion = 3;
const int led = 13;

// =============================================================== CONSTANTES =================================================================================
const unsigned long PERIODO = 16; // ms entre cada ciclo (≈ 60 veces por segundo, igual que draw() en Processing)
const float VELOCIDAD = 4; // píxeles que avanza el jugador por ciclo
const float FACTOR_DASH = 15; // el dash mueve 15 veces el paso normal
const unsigned long ESPERA_DASH = 1000; // ms de recarga del dash
const int ZONA_MUERTA = 80; // del joystick (centro = 512)
const float X_MIN = 370, X_MAX = 630; // límites del cuadro blanco
const float Y_MIN = 172, Y_MAX = 435;
const int N_PERSONAJES = 4; // opciones del menú
const unsigned long DURACION_LED = 200; // ms que dura encendido el LED al perder vida

// Modos: los cambia Processing con un caracter
const byte INTRO = 0; // 'I' (por defecto)
const byte MENU = 1; // 'M'
const byte JUEGO = 2; // 'G'
const byte FIN = 3; // 'F' (pantalla de derrota)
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

// Botón de selección
bool seleccionAnterior = false;
int seleccionEvento = 0; // 1 durante un solo envío cuando se presionó

// Temporizadores
unsigned long ultimoCiclo = 0;
unsigned long inicioLED = 0;
bool ledEncendido = false;

// =============================================================== SETUP ======================================================================================
void setup()
{
  pinMode(pinDash, INPUT_PULLUP);
  pinMode(pinSeleccion, INPUT_PULLUP);
  pinMode(led, OUTPUT);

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

  actualizarLED();
}

// =============================================================== FUNCIONES ==================================================================================

// ------ CALCULAR DIRECCION DEL JOYSTICK ------
void calcularDireccion(int joyX, int joyY)
{
  movX = (joyX - 512) / 512.0;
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
    direccion = -1;
  }
  else if (joyX > 700)
  {
    direccion = 1;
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

// ------ ELEGIR OPCION EN LA PANTALLA DE DERROTA ------
void actualizarFin(int joyY)
{
  if (joyY < 300) // joystick hacia arriba
  {
    opcionFin = 0; // REINICIAR
  }
  else if (joyY > 700) // joystick hacia abajo
  {
    opcionFin = 1; // MENÚ DE PERSONAJES
  }
}

// ------ ENVIAR DATOS A PROCESSING ------
// Formato: x,y,direccion,caminando,dashEvento,dashCarga,anteriorX,anteriorY,anteriorDireccion,seleccion,seleccionEvento,opcionFin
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
  Serial.println(opcionFin);
}

// ------ RECIBIR ORDENES DE PROCESSING ------
void leerSerial()
{
  while (Serial.available() > 0)
  {
    char dato = Serial.read();

    if (dato == 'L') // se perdió una vida
    {
      digitalWrite(led, HIGH);
      ledEncendido = true;
      inicioLED = millis();
    }
    else if (dato == 'I') // intro
    {
      modo = INTRO;
    }
    else if (dato == 'M') // menú
    {
      modo = MENU;
      estadoMenuJoystick = 1; // evita que un joystick ya inclinado mueva la selección apenas entra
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
      x = 500;
      y = 300;
      direccionMirada = 1;
      caminando = false;
      anteriorX = x;
      anteriorY = y;
      anteriorDireccion = direccionMirada;
      dashAnterior = true; // no cuenta la pulsación que ya estaba
      tiempoDash = millis() - ESPERA_DASH;
    }
  }
}

// ------ APAGAR LED DESPUES DE 200 ms ------
void actualizarLED()
{
  if (ledEncendido && millis() - inicioLED >= DURACION_LED)
  {
    digitalWrite(led, LOW);
    ledEncendido = false;
  }
}
