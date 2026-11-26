-- ==============================================================================
-- SUPABASE DATABASE SCHEMA FOR GOLD & SILVER HUID & TUNCH CENTER
-- ==============================================================================

-- 1. Create Enums for Metal, Status, and Purity
CREATE TYPE metal_type_enum AS ENUM ('GOLD', 'SILVER');

CREATE TYPE lot_status_enum AS ENUM (
    'INWARD',        -- Received from customer
    'TESTED',        -- Tunch/XRF testing completed
    'HUID_ALLOCATED',-- HUID assigned/laser marked
    'LABEL_PRINTED', -- Barcode labels generated and printed
    'DELIVERED'      -- Delivered back to jeweler
);

-- 2. Customers / Jewelers Table
CREATE TABLE IF NOT EXISTS public.customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    shop_name TEXT NOT NULL,
    phone TEXT NOT NULL,
    bis_reg_no TEXT,                         -- BIS Jeweller License / Registration No
    gst_no TEXT,
    address TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3. Lots / Challans Table
CREATE TABLE IF NOT EXISTS public.lots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_number TEXT UNIQUE NOT NULL,         -- Auto or manual (e.g. LOT-2026-0001)
    customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE RESTRICT,
    metal_type metal_type_enum NOT NULL DEFAULT 'GOLD',
    declared_purity TEXT NOT NULL,          -- e.g. '22K (916)', '18K (750)', 'Silver 925'
    tested_purity NUMERIC(5, 2),             -- XRF or Tunch purity % (e.g. 91.75)
    tunch_report_no TEXT,                   -- Assaying Lab voucher / report number
    status lot_status_enum NOT NULL DEFAULT 'INWARD',
    total_pieces INTEGER NOT NULL DEFAULT 0,
    total_gross_weight NUMERIC(10, 3) NOT NULL DEFAULT 0.000, -- Gross weight in grams (3 decimals)
    remarks TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 4. Individual Lot Items (Ornaments with HUID & Print Data)
CREATE TABLE IF NOT EXISTS public.lot_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.lots(id) ON DELETE CASCADE,
    serial_no INTEGER NOT NULL,              -- 1, 2, 3... within this specific lot
    product_name TEXT NOT NULL,              -- 'Ring', 'Chain', 'Bangle', 'Tops', etc.
    gross_weight NUMERIC(8, 3) NOT NULL,     -- Gross Weight in grams (e.g. 5.420)
    net_weight NUMERIC(8, 3),                -- Optional net weight
    huid_number TEXT NOT NULL,               -- 6-character alphanumeric code (e.g. 'AB12CD')
    is_printed BOOLEAN NOT NULL DEFAULT false,
    printed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    CONSTRAINT unique_lot_serial UNIQUE(lot_id, serial_no)
);

-- 5. Printer Profiles & Settings (Stored in Supabase so settings sync across desktop & mobile)
CREATE TABLE IF NOT EXISTS public.printer_settings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    terminal_name TEXT NOT NULL DEFAULT 'Laser Counter PC',
    printer_name TEXT NOT NULL DEFAULT 'TSC TE244',
    interface_type TEXT NOT NULL DEFAULT 'USB_WINDOWS', -- 'USB_WINDOWS', 'BLUETOOTH', 'NETWORK'
    label_width_mm NUMERIC(5, 1) NOT NULL DEFAULT 50.0,
    label_height_mm NUMERIC(5, 1) NOT NULL DEFAULT 12.0,
    gap_mm NUMERIC(4, 1) NOT NULL DEFAULT 2.0,
    dpi INTEGER NOT NULL DEFAULT 203,
    darkness INTEGER NOT NULL DEFAULT 10,
    speed INTEGER NOT NULL DEFAULT 3,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 6. Indexes for High-Speed Querying & Real-time Listeners
CREATE INDEX IF NOT EXISTS idx_lots_customer_id ON public.lots(customer_id);
CREATE INDEX IF NOT EXISTS idx_lots_lot_number ON public.lots(lot_number);
CREATE INDEX IF NOT EXISTS idx_lot_items_lot_id ON public.lot_items(lot_id);
CREATE INDEX IF NOT EXISTS idx_lot_items_huid ON public.lot_items(huid_number);

-- 7. Enable Row Level Security (RLS)
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lot_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.printer_settings ENABLE ROW LEVEL SECURITY;

-- 8. Policies (Public/Anon access enabled for local center operations or authenticated users)
CREATE POLICY "Allow public read-write for customers" ON public.customers FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public read-write for lots" ON public.lots FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public read-write for lot_items" ON public.lot_items FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public read-write for printer_settings" ON public.printer_settings FOR ALL USING (true) WITH CHECK (true);

-- 9. Trigger to Auto-Update Lot Statistics (Total Pieces & Total Gross Weight)
CREATE OR REPLACE FUNCTION public.update_lot_statistics()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE public.lots
    SET 
        total_pieces = (SELECT COUNT(*) FROM public.lot_items WHERE lot_id = COALESCE(NEW.lot_id, OLD.lot_id)),
        total_gross_weight = COALESCE((SELECT SUM(gross_weight) FROM public.lot_items WHERE lot_id = COALESCE(NEW.lot_id, OLD.lot_id)), 0.000),
        updated_at = timezone('utc'::text, now())
    WHERE id = COALESCE(NEW.lot_id, OLD.lot_id);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_lot_stats ON public.lot_items;
CREATE TRIGGER trigger_update_lot_stats
AFTER INSERT OR UPDATE OR DELETE ON public.lot_items
FOR EACH ROW EXECUTE FUNCTION public.update_lot_statistics();

-- 10. Sample Seed Data for Instant Testing
INSERT INTO public.customers (name, shop_name, phone, bis_reg_no, address)
VALUES 
    ('Ramesh Verma', 'Verma Jewellers', '9876543210', 'BIS-JWL-MH-00124', 'Zaveri Bazaar, Mumbai'),
    ('Anil Sharma', 'Shree Ram Gold Arts', '9822012345', 'BIS-JWL-DL-00981', 'Karol Bagh, New Delhi')
ON CONFLICT DO NOTHING;
