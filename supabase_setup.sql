-- Script SQL para configurar las tablas de Supabase
-- Ejecutar en el editor SQL de Supabase

-- Tabla de consentimientos
CREATE TABLE IF NOT EXISTS consentimientos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE UNIQUE,
  acepta BOOLEAN NOT NULL DEFAULT false,
  permite_imagenes BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Índice para consentimientos
CREATE INDEX idx_consentimientos_user_id ON consentimientos(user_id);

-- Tabla de historias clínicas
CREATE TABLE IF NOT EXISTS historias_clinicas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  nombre TEXT NOT NULL,
  apellido TEXT NOT NULL,
  telefono TEXT,
  ocupacion TEXT,
  sexo TEXT CHECK (sexo IN ('Masculino', 'Femenino', 'Otro')),
  edad INT CHECK (edad >= 0 AND edad <= 120),
  escala_dolor INT CHECK (escala_dolor >= 0 AND escala_dolor <= 10),
  motivo_consulta TEXT
);

-- Índices para historias clínicas
CREATE INDEX idx_historias_user_id ON historias_clinicas(user_id);
CREATE INDEX idx_historias_created_at ON historias_clinicas(created_at DESC);

-- Tabla de diagnósticos
CREATE TABLE IF NOT EXISTS diagnosticos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  house_brackmann_grade INT CHECK (house_brackmann_grade >= 1 AND house_brackmann_grade <= 6),
  asymmetry_score FLOAT CHECK (asymmetry_score >= 0 AND asymmetry_score <= 1),
  affected_side TEXT CHECK (affected_side IN ('left', 'right', 'bilateral', 'none')),
  metrics JSONB,
  photo_path TEXT,
  confidence FLOAT CHECK (confidence >= 0 AND confidence <= 1),
  is_genuine_paralysis BOOLEAN DEFAULT true,
  detected_features TEXT[]
);

-- Índices para mejorar el rendimiento
CREATE INDEX idx_diagnosticos_user_id ON diagnosticos(user_id);
CREATE INDEX idx_diagnosticos_created_at ON diagnosticos(created_at DESC);

-- Tabla de ejercicios completados
CREATE TABLE IF NOT EXISTS ejercicios_completados (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  exercise_id TEXT NOT NULL,
  completed_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  duration_seconds INT NOT NULL,
  repetitions_completed INT NOT NULL,
  quality_score FLOAT CHECK (quality_score >= 0 AND quality_score <= 1),
  metrics JSONB
);

-- Índices
CREATE INDEX idx_ejercicios_user_id ON ejercicios_completados(user_id);
CREATE INDEX idx_ejercicios_completed_at ON ejercicios_completados(completed_at DESC);
CREATE INDEX idx_ejercicios_exercise_id ON ejercicios_completados(exercise_id);

-- Tabla de sesiones programadas
CREATE TABLE IF NOT EXISTS sesiones_programadas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  scheduled_at TIMESTAMP WITH TIME ZONE NOT NULL,
  status TEXT CHECK (status IN ('pending', 'completed', 'skipped')) DEFAULT 'pending',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Índices
CREATE INDEX idx_sesiones_user_id ON sesiones_programadas(user_id);
CREATE INDEX idx_sesiones_scheduled_at ON sesiones_programadas(scheduled_at);
CREATE INDEX idx_sesiones_status ON sesiones_programadas(status);

-- Tabla de planes de rehabilitación
CREATE TABLE IF NOT EXISTS planes_rehabilitacion (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  diagnostico_id UUID REFERENCES diagnosticos(id) ON DELETE SET NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  exercises_json JSONB,
  weekly_frequency INT DEFAULT 4,
  session_duration_minutes INT DEFAULT 20
);

-- Índices
CREATE INDEX idx_planes_user_id ON planes_rehabilitacion(user_id);
CREATE INDEX idx_planes_diagnostico_id ON planes_rehabilitacion(diagnostico_id);

-- =============================================================================
-- SISTEMA DE ENTRENAMIENTO Y DATASET
-- =============================================================================

-- Tabla de imágenes del dataset de entrenamiento
CREATE TABLE IF NOT EXISTS dataset_imagenes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),

  -- Información de la imagen
  image_url TEXT NOT NULL, -- URL en Supabase Storage
  image_path TEXT NOT NULL, -- Ruta en el bucket

  -- Clasificación manual
  classification TEXT NOT NULL CHECK (classification IN ('normal', 'leve', 'moderada', 'severa', 'muy_severa')),
  house_brackmann_grade INT CHECK (house_brackmann_grade >= 1 AND house_brackmann_grade <= 6),
  affected_side TEXT CHECK (affected_side IN ('left', 'right', 'bilateral', 'none')),

  -- Métricas calculadas
  metrics JSONB, -- Todas las métricas calculadas
  calculated_score FLOAT, -- Score calculado por el sistema

  -- Metadatos
  verified BOOLEAN DEFAULT false, -- Si fue verificado por un experto
  verified_by UUID REFERENCES auth.users(id), -- Quién lo verificó
  verified_at TIMESTAMP WITH TIME ZONE,
  notes TEXT, -- Notas del revisor

  -- Para gestión
  uploaded_by UUID REFERENCES auth.users(id),
  is_training_set BOOLEAN DEFAULT true, -- true = entrenamiento, false = validación
  is_active BOOLEAN DEFAULT true -- Para desactivar imágenes de baja calidad
);

-- Índices para dataset_imagenes
CREATE INDEX idx_dataset_classification ON dataset_imagenes(classification);
CREATE INDEX idx_dataset_grade ON dataset_imagenes(house_brackmann_grade);
CREATE INDEX idx_dataset_verified ON dataset_imagenes(verified);
CREATE INDEX idx_dataset_active ON dataset_imagenes(is_active);
CREATE INDEX idx_dataset_training ON dataset_imagenes(is_training_set);

-- Tabla de estadísticas del dataset (valores de referencia calculados)
CREATE TABLE IF NOT EXISTS dataset_estadisticas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),

  -- Información de la versión
  version INT NOT NULL DEFAULT 1,
  total_images INT NOT NULL,
  normal_images INT NOT NULL,
  paralysis_images INT NOT NULL,

  -- Estadísticas por métrica (para rostros normales)
  mouth_asymmetry_mean FLOAT,
  mouth_asymmetry_std FLOAT,
  eye_closure_mean FLOAT,
  eye_closure_std FLOAT,
  eyebrow_asymmetry_mean FLOAT,
  eyebrow_asymmetry_std FLOAT,
  nasolabial_fold_mean FLOAT,
  nasolabial_fold_std FLOAT,
  lip_corner_symmetry_mean FLOAT,
  lip_corner_symmetry_std FLOAT,
  eyebrow_elevation_mean FLOAT,
  eyebrow_elevation_std FLOAT,

  -- Metadata
  is_active BOOLEAN DEFAULT true,
  calculated_by UUID REFERENCES auth.users(id),
  notes TEXT
);

-- Solo la versión activa debe ser única
CREATE UNIQUE INDEX idx_dataset_estadisticas_active ON dataset_estadisticas(is_active) WHERE is_active = true;

-- Tabla de logs de entrenamiento
CREATE TABLE IF NOT EXISTS dataset_training_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),

  -- Información del entrenamiento
  version INT NOT NULL,
  images_processed INT NOT NULL,
  accuracy FLOAT, -- Precisión del modelo
  false_positives INT,
  false_negatives INT,

  -- Configuración usada
  config JSONB,

  -- Resultados
  results JSONB,

  -- Metadata
  trained_by UUID REFERENCES auth.users(id),
  duration_seconds INT,
  notes TEXT
);

-- Políticas RLS (Row Level Security)
ALTER TABLE dataset_imagenes ENABLE ROW LEVEL SECURITY;
ALTER TABLE dataset_estadisticas ENABLE ROW LEVEL SECURITY;
ALTER TABLE dataset_training_logs ENABLE ROW LEVEL SECURITY;

-- Política: Admins pueden ver/editar todo
CREATE POLICY "Admins can do everything on dataset_imagenes"
  ON dataset_imagenes FOR ALL
  USING (auth.jwt() ->> 'role' = 'admin')
  WITH CHECK (auth.jwt() ->> 'role' = 'admin');

-- Política: Usuarios autenticados pueden ver imágenes verificadas
CREATE POLICY "Authenticated users can view verified images"
  ON dataset_imagenes FOR SELECT
  USING (auth.role() = 'authenticated' AND verified = true AND is_active = true);

-- Política: Todos pueden ver estadísticas activas
CREATE POLICY "Everyone can view active statistics"
  ON dataset_estadisticas FOR SELECT
  USING (is_active = true);

-- Política: Solo admins en logs
CREATE POLICY "Admins can view training logs"
  ON dataset_training_logs FOR SELECT
  USING (auth.jwt() ->> 'role' = 'admin');

-- =============================================================================
-- STORAGE BUCKET PARA DATASET
-- =============================================================================

-- Crear bucket para imágenes del dataset (ejecutar en el panel de Storage)
-- Bucket name: dataset-images
-- Public: false
-- File size limit: 10MB
-- Allowed MIME types: image/jpeg, image/png, image/jpg

-- Políticas de storage (ejecutar después de crear el bucket)
-- INSERT INTO storage.buckets (id, name, public) VALUES ('dataset-images', 'dataset-images', false);

-- CREATE POLICY "Authenticated users can upload dataset images"
--   ON storage.objects FOR INSERT
--   WITH CHECK (bucket_id = 'dataset-images' AND auth.role() = 'authenticated');

-- CREATE POLICY "Authenticated users can read dataset images"
--   ON storage.objects FOR SELECT
--   USING (bucket_id = 'dataset-images' AND auth.role() = 'authenticated');

-- CREATE POLICY "Admins can delete dataset images"
--   ON storage.objects FOR DELETE
--   USING (bucket_id = 'dataset-images' AND auth.jwt() ->> 'role' = 'admin');

-- Políticas de seguridad RLS (Row Level Security)

-- Habilitar RLS en todas las tablas
ALTER TABLE consentimientos ENABLE ROW LEVEL SECURITY;
ALTER TABLE historias_clinicas ENABLE ROW LEVEL SECURITY;
ALTER TABLE diagnosticos ENABLE ROW LEVEL SECURITY;
ALTER TABLE ejercicios_completados ENABLE ROW LEVEL SECURITY;
ALTER TABLE sesiones_programadas ENABLE ROW LEVEL SECURITY;
ALTER TABLE planes_rehabilitacion ENABLE ROW LEVEL SECURITY;

-- Políticas para consentimientos
CREATE POLICY "Users can view their own consentimientos"
  ON consentimientos FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own consentimientos"
  ON consentimientos FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own consentimientos"
  ON consentimientos FOR UPDATE
  USING (auth.uid() = user_id);

-- Políticas para historias_clinicas
CREATE POLICY "Users can view their own historias_clinicas"
  ON historias_clinicas FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own historias_clinicas"
  ON historias_clinicas FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own historias_clinicas"
  ON historias_clinicas FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own historias_clinicas"
  ON historias_clinicas FOR DELETE
  USING (auth.uid() = user_id);

-- Políticas para diagnosticos
CREATE POLICY "Users can view their own diagnosticos"
  ON diagnosticos FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own diagnosticos"
  ON diagnosticos FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own diagnosticos"
  ON diagnosticos FOR UPDATE
  USING (auth.uid() = user_id);

-- Políticas para ejercicios_completados
CREATE POLICY "Users can view their own ejercicios"
  ON ejercicios_completados FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own ejercicios"
  ON ejercicios_completados FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Políticas para sesiones_programadas
CREATE POLICY "Users can view their own sesiones"
  ON sesiones_programadas FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own sesiones"
  ON sesiones_programadas FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own sesiones"
  ON sesiones_programadas FOR UPDATE
  USING (auth.uid() = user_id);

-- Políticas para planes_rehabilitacion
CREATE POLICY "Users can view their own planes"
  ON planes_rehabilitacion FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own planes"
  ON planes_rehabilitacion FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Crear bucket de Storage para fotos faciales
-- Ejecutar en la consola de Storage:
-- 1. Crear bucket llamado 'facial-analysis'
-- 2. Configurar como público o privado según preferencia

-- Políticas para Storage (ejecutar en la sección de Storage Policies)
-- CREATE POLICY "Users can upload their own photos"
-- ON storage.objects FOR INSERT TO authenticated
-- WITH CHECK (bucket_id = 'facial-analysis' AND (storage.foldername(name))[1] = 'diagnosis_photos');

-- CREATE POLICY "Users can read their own photos"
-- ON storage.objects FOR SELECT TO authenticated
-- USING (bucket_id = 'facial-analysis');

-- CREATE POLICY "Users can delete their own photos"
-- ON storage.objects FOR DELETE TO authenticated
-- USING (bucket_id = 'facial-analysis');

