-- +goose Up
-- ═══════════════════════════════════════════════════════════════════════════
-- P5 DownWind Day de Natal — sábado, 12/12/2026.
-- Rota: Prainha → P5 Kite House, com transfer da P5 até a Prainha e festa de
-- confraternização na P5 na chegada.
-- Dois ingressos na mesma turma (as vagas são compartilhadas):
--   R$ 100 (sem lycra) · R$ 120 (com lycra exclusiva P5). 20 vagas.
-- Evento principal ("/"): fica ligado ao evento padrão (…e1), sem tocar em
-- nenhum outro evento.
-- Abertura às 7h na P5 com café da manhã; a van sai para a Prainha às 8h30,
-- no máximo. Término (18h) é estimativa; ajuste a turma no Admin se mudar.
-- ═══════════════════════════════════════════════════════════════════════════
-- +goose StatementBegin
INSERT INTO activities (id, title, slug, instructor, duration_minutes, description, display_order, vendor_id, event_id) VALUES
  ('00000000-0000-0000-0000-000000000206', 'DownWind de Natal · Prainha → P5', 'downwind-natal-p5-12dez', 'Equipe P5', 660,
   'Downwind de Natal da Prainha até a P5 Kite House, com café da manhã na P5, van da P5 até a Prainha, apoio na água da equipe P5 e dos kite boys, e festa de confraternização na chegada.', 1,
   '00000000-0000-0000-0000-0000000000f5', '00000000-0000-0000-0000-0000000000e1')
ON CONFLICT (id) DO NOTHING;

INSERT INTO products (id, title, slug, description, type, includes_breakfast, price_cents, featured, active, display_order, choose_one_activity, event_id) VALUES
  ('00000000-0000-0000-0000-000000000308', 'P5 DownWind Day de Natal · Sem lycra', 'downwind-natal-p5-12dez-sem-lycra',
   'Prainha → P5 Kite House. Inclui café da manhã na P5 a partir das 7h, van da P5 até a Prainha (saída às 8h30), hidratação, gorro de Papai Noel, apoio na água durante o percurso, apoio dos kite boys, registro fotográfico, day use na P5, brinde natalino na chegada, uma caipirinha ou água de coco de cortesia e a festa de confraternização na P5.',
   'class', false, 10000, true, true, 1, false, '00000000-0000-0000-0000-0000000000e1'),
  ('00000000-0000-0000-0000-000000000309', 'P5 DownWind Day de Natal · Com lycra exclusiva P5', 'downwind-natal-p5-12dez-com-lycra',
   'Tudo do ingresso sem lycra + a lycra exclusiva P5.',
   'class', false, 12000, false, true, 2, false, '00000000-0000-0000-0000-0000000000e1')
ON CONFLICT (id) DO NOTHING;

INSERT INTO product_activities (product_id, activity_id) VALUES
  ('00000000-0000-0000-0000-000000000308', '00000000-0000-0000-0000-000000000206'),
  ('00000000-0000-0000-0000-000000000309', '00000000-0000-0000-0000-000000000206')
ON CONFLICT DO NOTHING;

INSERT INTO class_sessions (id, activity_id, starts_at, ends_at, capacity, status)
VALUES (
  '00000000-0000-0000-0000-000000000406',
  '00000000-0000-0000-0000-000000000206',
  '2026-12-12 07:00:00-03',
  '2026-12-12 18:00:00-03',
  20,
  'scheduled'
)
ON CONFLICT (id) DO NOTHING;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DELETE FROM class_sessions     WHERE id = '00000000-0000-0000-0000-000000000406';
DELETE FROM product_activities WHERE product_id IN ('00000000-0000-0000-0000-000000000308', '00000000-0000-0000-0000-000000000309');
DELETE FROM products           WHERE id IN ('00000000-0000-0000-0000-000000000308', '00000000-0000-0000-0000-000000000309');
DELETE FROM activities         WHERE id = '00000000-0000-0000-0000-000000000206';
-- +goose StatementEnd
