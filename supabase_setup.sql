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

