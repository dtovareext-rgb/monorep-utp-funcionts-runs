**Para:** [ops / Calidad / solicitante del ticket]  
**Asunto:** Listo — ajuste SONDEO en colas RA y regularización 21/09–02/10

Hola,

Cerramos el pedido de **Prospección / Sondeo** en colas RA.

**Qué pedían**
- No penalizar SONDEO en colas/tipificación RA.
- Validar los ~696 registros del **21/09 al 02/10** y regularizar lo que correspondiera.
- (También: llamadas sin contacto / buzón como no evaluables.)

**Qué hicimos**
1. **Regla hacia adelante:** en tipificación RA o cola RA (`RA_CENTRAL_*`, Nacional RA, etc.), el criterio SONDEO queda en **NA** (no suma ni resta). Ya está aplicado en el proceso diario.
2. **Tramo 21/09–02/10:** el reporte de ~696 encaja con colas RA (~703). Al cubrir también tipificación RA y colas `RA_*`, regularizamos **1.233** evaluaciones a NA. En ese tramo ya no quedan RA con SONDEO en 0.
3. **Día de control (30/11):** regeneramos el día para revisión; en RA del día, SONDEO quedó 100 % en NA.

**Pendiente a confirmar con ustedes**
- Que en Zoho el valor **NA** en `_Prospección_Sondeo` se interprete bien (no evaluable / no penaliza).
- Sobre **buzón / sin contacto efectivo:** en ese tramo no vimos una señal de texto clara para marcarlas aparte; si tienen ejemplos o tipificación CRM, afinamos esa parte en un siguiente paso.

Cualquier duda o si quieren mirar juntos el 30/11, avisen.

Saludos,  
Diego
