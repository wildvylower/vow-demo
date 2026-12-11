-- ==============================================================================
-- VOW WEDDING ORGANIZER SYSTEM - INITIAL SUPER ADMIN SEED SCRIPT
-- Jalankan script ini di Supabase SQL Editor jika ingin membuat akun Super Admin awal
-- ==============================================================================

-- 1. Buat user di auth.users (Ganti email dan password sesuai keinginan)
-- Catatan: Supabase menggunakan pgcrypto untuk hash password
DO $$
DECLARE
    new_user_id UUID := gen_random_uuid();
    admin_email TEXT := 'admin@vow.com';
    admin_password TEXT := 'Admin12345!';
BEGIN
    -- Cek jika email belum ada
    IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = admin_email) THEN
        INSERT INTO auth.users (
            instance_id,
            id,
            aud,
            role,
            email,
            encrypted_password,
            email_confirmed_at,
            recovery_sent_at,
            last_sign_in_at,
            raw_app_meta_data,
            raw_user_meta_data,
            created_at,
            updated_at,
            confirmation_token,
            email_change,
            email_change_token_new,
            recovery_token
        ) VALUES (
            '00000000-0000-0000-0000-000000000000',
            new_user_id,
            'authenticated',
            'authenticated',
            admin_email,
            crypt(admin_password, gen_salt('bf')),
            NOW(),
            NOW(),
            NOW(),
            '{"provider":"email","providers":["email"]}',
            '{"full_name":"Super Administrator","role":"SUPER_ADMIN"}',
            NOW(),
            NOW(),
            '',
            '',
            '',
            ''
        );

        -- Insert ke profiles dengan role SUPER_ADMIN
        INSERT INTO public.profiles (id, full_name, role, email, is_active)
        VALUES (new_user_id, 'Super Administrator', 'SUPER_ADMIN', admin_email, TRUE)
        ON CONFLICT (id) DO UPDATE SET role = 'SUPER_ADMIN';

        RAISE NOTICE 'Akun Super Admin berhasil dibuat: %', admin_email;
    ELSE
        -- Jika user sudah ada, pastikan role di profiles adalah SUPER_ADMIN
        UPDATE public.profiles
        SET role = 'SUPER_ADMIN'
        WHERE email = admin_email;

        RAISE NOTICE 'User % sudah ada, role diperbarui menjadi SUPER_ADMIN.', admin_email;
    END IF;
END $$;

