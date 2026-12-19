// El paso 0 es el primer ataque. Giro positivo desplaza a la derecha.
{ |paso, pulsos, giro, pasos = 16|
    (((paso - giro) * pulsos) % pasos) < pulsos
}
