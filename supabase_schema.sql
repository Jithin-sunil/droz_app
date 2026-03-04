-- 0. Drop existing table to create a fresh one
DROP TABLE IF EXISTS public.experiments CASCADE;

-- 1. Create the experiments table
CREATE TABLE public.experiments (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
    experiment_name text NOT NULL,
    type text CHECK (type IN ('upload', 'record')) NOT NULL,
    file_name text,
    file_size bigint,
    status text DEFAULT 'processing'::text CHECK (status IN ('processing', 'completed', 'failed')),
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. Create an index on user_id for faster lookups
CREATE INDEX experiments_user_id_idx ON public.experiments(user_id);

-- 3. Set up Row Level Security (RLS) policies
ALTER TABLE public.experiments ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only see their own experiments
CREATE POLICY "Users can view their own experiments"
    ON public.experiments
    FOR SELECT
    USING (auth.uid() = user_id);

-- Policy: Users can insert their own experiments
CREATE POLICY "Users can insert their own experiments"
    ON public.experiments
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Policy: Users can update their own experiments (e.g., status updates)
CREATE POLICY "Users can update their own experiments"
    ON public.experiments
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Policy: Users can delete their own experiments
CREATE POLICY "Users can delete their own experiments"
    ON public.experiments
    FOR DELETE
    USING (auth.uid() = user_id);

-- 4. Enable realtime
DROP PUBLICATION IF EXISTS supabase_realtime CASCADE;
CREATE PUBLICATION supabase_realtime;
ALTER PUBLICATION supabase_realtime ADD TABLE public.experiments;

-- 5. Create storage buckets 
-- Note: If these already exist, this might throw an error. In Supabase Dashboard, you may need to delete them manually first if you want them completely fresh.
INSERT INTO storage.buckets (id, name, public) VALUES ('videos', 'videos', false) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('results', 'results', false) ON CONFLICT DO NOTHING;

-- 6. Storage Bucket Policies (Allowing authenticated users to upload and download)
-- For videos:
CREATE POLICY "Users can upload videos" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id = 'videos' AND auth.uid() = owner);
CREATE POLICY "Users can view videos" ON storage.objects FOR SELECT TO authenticated USING (bucket_id = 'videos' AND auth.uid() = owner);

-- For results:
CREATE POLICY "Users can upload results" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id = 'results');
CREATE POLICY "Users can view results" ON storage.objects FOR SELECT TO authenticated USING (bucket_id = 'results');
