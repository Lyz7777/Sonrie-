# 📚 Guía para Obtener Dataset de Parálisis Facial

## ⚠️ Importante: Uso de Imágenes Reales

Este proyecto requiere **imágenes reales de personas con parálisis facial**, NO imágenes generadas por IA. Las imágenes sintéticas no son válidas para entrenamiento médico porque:

- No representan la variabilidad real de la condición
- Pueden introducir sesgos y artefactos
- No cumplen con estándares médicos para diagnóstico

## 🏥 Fuentes Legítimas de Imágenes Médicas

### 1. Kaggle Medical Datasets
- **URL**: https://www.kaggle.com/datasets
- **Búsqueda**: "facial palsy" OR "bell's palsy" OR "facial paralysis"
- **Licencia**: Varía por dataset (revisa cada uno)
- **Cómo usar**:
  1. Crea una cuenta en Kaggle
  2. Busca datasets relacionados
  3. Descarga los datasets permitidos
  4. Lee la licencia antes de usar

### 2. NIH National Library of Medicine (MedPix)
- **URL**: https://medpix.nlm.nih.gov/
- **Búsqueda**: "Facial nerve palsy"
- **Licencia**: Dominio público para uso educativo
- **Características**:
  - Imágenes de casos clínicos reales
  - Incluye metadatos médicos
  - Gratis para uso educativo

### 3. OpenNeuro
- **URL**: https://openneuro.org/
- **Búsqueda**: "Facial movement disorders"
- **Licencia**: Dominio público (CC0)
- **Tipo**: Datos de neuroimagen

### 4. PhysioNet
- **URL**: https://physionet.org/
- **Búsqueda**: "Facial analysis datasets"
- **Licencia**: Varía por dataset
- **Características**:
  - Datos fisiológicos y médicos
  - Requiere registro

### 5. YouTube Medical Education
- **Canales recomendados**:
  - Medical Education Channels
  - Neurology Case Studies
  - Physical Therapy Channels
- **Nota**: Requiere permiso explícito del creador para uso con fines de entrenamiento
- **Método**: Contacta al creador del contenido para solicitar permiso

## 📊 Escala House-Brackmann

Tu dataset debe incluir ejemplos de todos los grados:

| Grado | Descripción | Características |
|-------|-------------|-----------------|
| **I** | Normal | Sin asimetría visible |
| **II** | Disfunción Leve | Asimetría apenas perceptible, cierre ocular completo con esfuerzo |
| **III** | Disfunción Moderada | Asimetría obvia pero no desfigurante, cierre ocular completo con esfuerzo |
| **IV** | Disfunción Moderada-Severa | Debilidad obvia, asimetría desfigurante, cierre ocular incompleto |
| **V** | Disfunción Severa | Apenas movimiento perceptible, cierre ocular incompleto |
| **VI** | Parálisis Total | Sin movimiento facial |

## 🔧 Procesamiento de Imágenes

### Conversión a Escala de Grises

El análisis facial se hace en escala de grises para:
- Reducir dimensionalidad (3 canales → 1 canal)
- Eliminar distracciones de color
- Mejorar detección de características
- Reducir tamaño de archivos

### Uso de OpenCV para Extracción de Características

```javascript
// Ejemplo de procesamiento con OpenCV.js (ya incluido en index.html)
const src = cv.imread(imageElement);
const gray = new cv.Mat();
cv.cvtColor(src, gray, cv.COLOR_RGBA2GRAY);

// Detectar bordes (útil para análisis de asimetrías)
const edges = new cv.Mat();
cv.Canny(gray, edges, 50, 150);

// Detectar contornos faciales
const contours = new cv.MatVector();
const hierarchy = new cv.Mat();
cv.findContours(edges, contours, hierarchy, cv.RETR_EXTERNAL, cv.CHAIN_APPROX_SIMPLE);
```

## 📁 Organización del Dataset

Organiza tus imágenes en carpetas por grado:

```
facial_palsy_dataset/
├── grade_I/
│   ├── patient001_neutral.jpg
│   ├── patient001_smile.jpg
│   └── ...
├── grade_II/
│   ├── patient002_neutral.jpg
│   ├── patient002_smile.jpg
│   └── ...
├── grade_III/
│   └── ...
├── grade_IV/
│   └── ...
├── grade_V/
│   └── ...
├── grade_VI/
│   └── ...
└── control/
    └── (rostros sin parálisis)
```

## ⚖️ Consideraciones Legales y Éticas

### ✅ Debes:
- Verificar la licencia de cada imagen
- Cumplir con HIPAA (EE.UU.) o GDPR (EU) para datos médicos
- Anonimizar todas las imágenes (eliminar metadatos EXIF)
- Documentar la fuente de cada imagen
- Obtener consentimiento informado si recolectas tus propias imágenes
- Usar las imágenes solo para el propósito autorizado

### ❌ No debes:
- Usar imágenes sin permiso
- Compartir datos médicos sin anonimizar
- Usar imágenes generadas por IA para entrenamiento médico
- Ignorar las restricciones de licencia
- Usar imágenes de redes sociales sin consentimiento

## 🚀 Cómo Usar el Gestor de Dataset en la App

### 1. Acceder al Gestor
```dart
// La app incluye una pantalla para gestionar datasets
// Accede desde: /dataset-manager
```

### 2. Seleccionar Imágenes Locales
- Haz clic en "Seleccionar Imágenes Locales"
- Elige múltiples imágenes desde tu ordenador
- Las imágenes se procesan localmente

### 3. Procesar en Escala de Grises
- Selecciona las imágenes a procesar
- Haz clic en "Procesar en Escala de Grises"
- Las imágenes procesadas se descargan automáticamente

### 4. Guardar en tu Ordenador
- Las imágenes se guardan en la carpeta de Descargas
- Organízalas manualmente según el grado
- NO se suben a la base de datos (se quedan en tu PC)

## 🔬 Detección con TensorFlow.js y MediaPipe

La app usa:
- **TensorFlow.js**: Framework de ML en JavaScript
- **MediaPipe Face Mesh**: 468 puntos clave faciales
- **Análisis de asimetría**: Comparación lado izquierdo vs derecho

### Puntos Clave Importantes:
- **Boca**: Índices 61, 291, 13, 14
- **Ojos**: Índices 33, 263, 159, 386, 145, 374
- **Cejas**: Índices 70, 300, 107, 336
- **Mejillas**: Índices 205, 425

## 📖 Referencias Académicas

1. **House-Brackmann Scale**: House, J. W., & Brackmann, D. E. (1985). "Facial nerve grading system." Otolaryngology–Head and Neck Surgery.

2. **Automated Facial Analysis**: Gaber, A., et al. (2019). "Automated grading of facial paralysis using deep learning."

3. **MediaPipe**: Google Research. "MediaPipe Face Mesh" - https://google.github.io/mediapipe/

## 🆘 Solución de Problemas

### Problema: "No se detectó ningún rostro"
- Asegúrate de que la imagen tenga buena iluminación
- El rostro debe estar de frente a la cámara
- Evita obstrucciones (pelo, gafas oscuras)

### Problema: "MissingPluginException en web"
- Normal: Google ML Kit no funciona en web
- La app usa automáticamente TensorFlow.js en web
- Recarga la página si los scripts no cargan

### Problema: "Error de CORS al descargar imágenes"
- Algunas fuentes bloquean descargas por CORS
- Descarga manualmente desde el navegador
- Usa APIs que permitan CORS

## 📞 Contacto y Contribuciones

Si encuentras datasets públicos adicionales o tienes sugerencias:
1. Documenta la fuente y licencia
2. Verifica que sean imágenes reales
3. Comparte responsablemente

---

**Última actualización**: 2025
**Versión**: 1.0

