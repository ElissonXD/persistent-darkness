#!/usr/bin/env python3
"""Padroniza os sprites do player: mesmo tamanho de celula, pes no mesmo ponto, escala por animacao.

PROBLEMA QUE RESOLVE
    Cada animacao veio de uma folha com tamanho de celula diferente e o AnimatedSprite2D usa uma escala
    so. O personagem muda de tamanho e "pula" de posicao quando troca de animacao.

O QUE O SCRIPT FAZ
    1. Le as animacoes do player.tscn (SpriteFrames): quais folhas, quais recortes, velocidade e loop.
    2. Mede onde esta o personagem em cada frame (pixels nao transparentes).
    3. Aplica o fator de escala de cada animacao (arquivo JSON). Com --auto-scale o script calcula os
       fatores sozinho pela MASSA do personagem (quantidade de pixels opacos), que varia bem menos com
       a pose do que a altura (espada erguida aumenta a altura, mas nao a massa).
    4. Recorta cada frame e cola numa celula IGUAL para todas as animacoes, com os pes sempre no mesmo
       ponto (centro horizontal, base da celula).
    5. Gera uma tira PNG por animacao, um SpriteFrames novo (.tres) e uma imagem de previa.

COMO USAR (rodar na raiz do projeto; precisa de Pillow: pip install pillow)
    python tools/normalize_player_sprites.py
    -> olhe assets/sprites/player/normalized/preview.png e a tabela impressa
    -> ajuste tools/player_sprite_scales.json (ex.: {"run": 1.3}) e rode de novo, ate ficar bom
    -> no player.tscn, AnimatedSprite2D > Sprite Frames > Carregar game/resources/player_frames.tres
       e coloque Scale e Offset exatamente como o script imprimir no final.

Os arquivos originais NAO sao alterados.
"""
import argparse
import json
import re
import sys
from pathlib import Path
from statistics import median

from PIL import Image, ImageDraw

ALPHA_MIN = 8  # pixels com alpha menor ou igual a isso nao contam como personagem
PAD = 8        # margem (px) em volta do maior personagem na celula nova


def parse_animations(tscn_text):
    """Devolve [{name, loop, speed, frames: [(duration, path_da_folha, (x, y, w, h))]}] na ordem do arquivo."""
    textures = {i: p for p, i in re.findall(r'\[ext_resource type="Texture2D"[^\]]*path="([^"]+)" id="([^"]+)"\]', tscn_text)}
    atlas = {}
    for m in re.finditer(r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\natlas = ExtResource\("([^"]+)"\)\nregion = Rect2\(([^)]*)\)', tscn_text):
        x, y, w, h = (int(round(float(v))) for v in m.group(3).split(","))
        atlas[m.group(1)] = (textures[m.group(2)], (x, y, w, h))

    start = tscn_text.index('type="SpriteFrames"')
    end = tscn_text.index('[node name="Player"') if '[node name="Player"' in tscn_text else len(tscn_text)
    body = tscn_text[start:end]
    animations = []
    for a in re.finditer(r'"frames": \[(.*?)\],\n"loop": (\w+),\n"name": &"([^"]+)",\n"speed": ([\d.]+)', body, re.S):
        frames = []
        for duration, atlas_id in re.findall(r'"duration": ([\d.]+),\n"texture": SubResource\("([^"]+)"\)', a.group(1)):
            path, region = atlas[atlas_id]
            frames.append((float(duration), path, region))
        animations.append({"name": a.group(3), "loop": a.group(2) == "true", "speed": float(a.group(4)), "frames": frames})
    return animations


def content_bbox(img):
    """Retangulo (l, t, r, b) do que nao e transparente, ou None se o frame for vazio."""
    return img.getchannel("A").point(lambda a: 255 if a > ALPHA_MIN else 0).getbbox()


def content_area(img):
    """Quantidade de pixels do personagem (nao transparentes) no frame."""
    return img.getchannel("A").point(lambda a: 255 if a > ALPHA_MIN else 0).histogram()[255]


def res_to_file(root, res_path):
    return root / res_path.replace("res://", "")


def apply_to_tscn(tscn_path, tres_res_path, scale, offset_y):
    """Faz o AnimatedSprite2D do player.tscn usar o SpriteFrames novo, com Scale e Offset calculados."""
    text = tscn_path.read_text(encoding="utf-8")
    ext_id = "99_pframes"
    ext_line = f'[ext_resource type="SpriteFrames" path="{tres_res_path}" id="{ext_id}"]'
    if f'id="{ext_id}"' in text:
        text = re.sub(r'\[ext_resource type="SpriteFrames"[^\n]*id="99_pframes"\]', ext_line, text)
    else:
        last = list(re.finditer(r'^\[ext_resource [^\n]*\]$', text, re.M))[-1]
        text = text[:last.end()] + "\n" + ext_line + text[last.end():]

    m = re.search(r'(\[node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="\."[^\]]*\]\n)(.*?)(?=\n\n|\n\[|\Z)', text, re.S)
    if not m:
        sys.exit("Nao achei o no AnimatedSprite2D no player.tscn.")
    props = [l for l in m.group(2).split("\n") if l and not re.match(r"(scale|offset|sprite_frames) = ", l)]
    props = [f"scale = Vector2({scale:.4f}, {scale:.4f})", f"offset = Vector2(0, {offset_y:.2f})", f'sprite_frames = ExtResource("{ext_id}")'] + props
    text = text[:m.start(2)] + "\n".join(props) + text[m.end(2):]
    tscn_path.write_text(text, encoding="utf-8")


def main():
    ap = argparse.ArgumentParser(description="Padroniza os sprites do player (ver topo do arquivo).")
    ap.add_argument("--root", default=".", help="raiz do projeto (onde fica o project.godot)")
    ap.add_argument("--tscn", default="game/scenes/player/player.tscn")
    ap.add_argument("--out", default="assets/sprites/player/normalized", help="pasta das tiras novas")
    ap.add_argument("--tres", default="game/resources/player_frames.tres", help="SpriteFrames gerado")
    ap.add_argument("--scales", default="tools/player_sprite_scales.json", help="fator de escala por animacao")
    ap.add_argument("--reference", default="idle", help="animacao usada como referencia de tamanho")
    ap.add_argument("--anchor", choices=["first", "mean", "frame"], default="first",
                    help="centro horizontal do personagem: do 1o frame, media dos frames ou de cada frame")
    ap.add_argument("--base-scale", type=float, default=0.26, help="escala atual do AnimatedSprite2D")
    ap.add_argument("--feet-y", type=float, default=40.0, help="y dos pes no player (metade da altura da colisao)")
    ap.add_argument("--auto-scale", action="store_true",
                    help="calcula o fator de cada animacao pela massa do personagem e grava no JSON de escalas")
    ap.add_argument("--apply", action="store_true", help="aplica SpriteFrames, Scale e Offset no player.tscn (use git para desfazer)")
    ap.add_argument("--body-height", type=float, default=80.0, help="altura que o personagem deve ter em jogo (px)")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    tscn = root / args.tscn
    if not tscn.exists():
        sys.exit(f"Nao achei {tscn}. Rode na raiz do projeto ou use --root.")
    animations = parse_animations(tscn.read_text(encoding="utf-8"))
    if not animations:
        sys.exit("Nenhuma animacao encontrada no SpriteFrames do tscn.")

    # ---- passo 0: recorta e mede cada frame original (altura e massa do personagem) ----
    sheets = {}
    raw_frames, raw_boxes, stats = {}, {}, {}  # stats: nome -> (celula original, altura mediana, area mediana)
    for anim in animations:
        name = anim["name"]
        raw = []
        for _, path, (x, y, w, h) in anim["frames"]:
            if path not in sheets:
                sheets[path] = Image.open(res_to_file(root, path)).convert("RGBA")
            raw.append(sheets[path].crop((x, y, x + w, y + h)))
        boxes = [content_bbox(f) for f in raw]
        heights = [b[3] - b[1] for b in boxes if b]
        areas = [content_area(f) for f, b in zip(raw, boxes) if b]
        raw_frames[name], raw_boxes[name] = raw, boxes
        stats[name] = (f"{raw[0].width}x{raw[0].height}", median(heights) if heights else 0, median(areas) if areas else 0)

    ref_h = stats.get(args.reference, (None, 0, 0))[1] or 0
    ref_area = stats.get(args.reference, (None, 0, 0))[2] or 0
    mass_ratio = {n: ((s[2] / ref_area) ** 0.5 if ref_area and s[2] else 0) for n, s in stats.items()}

    # ---- fatores de escala: do JSON, ou calculados pela massa com --auto-scale ----
    scales_file = root / args.scales
    if args.auto_scale:
        scales = {n: (round(min(2.5, max(0.4, 1.0 / r)), 2) if r else 1.0) for n, r in mass_ratio.items()}
        scales[args.reference] = 1.0
        scales_file.parent.mkdir(parents=True, exist_ok=True)
        scales_file.write_text(json.dumps(scales, indent=2) + "\n", encoding="utf-8")
        print(f"--auto-scale: fatores calculados pela massa e gravados em {args.scales} (edite para ajustar depois).\n")
    elif scales_file.exists():
        scales = json.loads(scales_file.read_text(encoding="utf-8"))
    else:
        scales = {a["name"]: 1.0 for a in animations}
        scales_file.parent.mkdir(parents=True, exist_ok=True)
        scales_file.write_text(json.dumps(scales, indent=2) + "\n", encoding="utf-8")
        print(f"Criei {args.scales} com escala 1.0 em todas as animacoes. Edite ou use --auto-scale.\n")

    # ---- passo 1: escala cada frame e posiciona ----
    processed = {}  # nome -> lista de (conteudo_recortado | None, ax_dentro_do_recorte)
    for anim in animations:
        name = anim["name"]
        s = float(scales.get(name, 1.0))
        raw, boxes = raw_frames[name], raw_boxes[name]
        centers = [(b[0] + b[2]) / 2 for b in boxes if b]
        if args.anchor == "first":
            fixed_cx = centers[0] if centers else 0
        elif args.anchor == "mean":
            fixed_cx = sum(centers) / len(centers) if centers else 0
        else:
            fixed_cx = None

        frames = []
        for img, box in zip(raw, boxes):
            if box is None:
                frames.append((None, 0))
                continue
            cx = (box[0] + box[2]) / 2 if fixed_cx is None else fixed_cx
            scaled = img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.Resampling.LANCZOS) if s != 1.0 else img
            sbox = content_bbox(scaled)
            if sbox is None:
                frames.append((None, 0))
                continue
            content = scaled.crop(sbox)
            frames.append((content, cx * s - sbox[0]))
        processed[name] = frames

    # ---- passo 2: tamanho da celula nova (cabe o maior personagem em qualquer animacao) ----
    half_w = max((max(ax, c.width - ax) for fr in processed.values() for c, ax in fr if c is not None), default=1)
    up = max((c.height for fr in processed.values() for c, _ in fr if c is not None), default=1)
    cell_w = int(2 * half_w + 2 * PAD + 1) // 2 * 2
    cell_h = int(up + 2 * PAD)
    feet_x, feet_y = cell_w // 2, cell_h - PAD

    # ---- passo 3: monta as tiras ----
    out_dir = root / args.out
    out_dir.mkdir(parents=True, exist_ok=True)
    strips = {}
    for anim in animations:
        name = anim["name"]
        frames = processed[name]
        strip = Image.new("RGBA", (cell_w * len(frames), cell_h), (0, 0, 0, 0))
        for i, (content, ax) in enumerate(frames):
            if content is None:
                continue
            strip.paste(content, (i * cell_w + round(feet_x - ax), feet_y - content.height))
        strip.save(out_dir / f"{name}.png")
        strips[name] = strip

    # ---- passo 4: SpriteFrames (.tres) ----
    res_out = "res://" + Path(args.out).as_posix().strip("/")
    safe = lambda n: re.sub(r"[^A-Za-z0-9]", "_", n)
    ext_lines, sub_lines, anim_blocks = [], [], []
    for k, anim in enumerate(animations, 1):
        name = anim["name"]
        ext_id = f"{k}_{safe(name)}"
        ext_lines.append(f'[ext_resource type="Texture2D" path="{res_out}/{name}.png" id="{ext_id}"]')
        frame_blocks = []
        for i, (duration, _, _) in enumerate(anim["frames"]):
            sub_id = f"AtlasTexture_{safe(name)}_{i}"
            sub_lines.append(f'[sub_resource type="AtlasTexture" id="{sub_id}"]\natlas = ExtResource("{ext_id}")\nregion = Rect2({i * cell_w}, 0, {cell_w}, {cell_h})\n')
            frame_blocks.append(f'{{\n"duration": {duration},\n"texture": SubResource("{sub_id}")\n}}')
        anim_blocks.append(f'{{\n"frames": [{", ".join(frame_blocks)}],\n"loop": {"true" if anim["loop"] else "false"},\n"name": &"{name}",\n"speed": {anim["speed"]}\n}}')
    steps = len(ext_lines) + len(sub_lines) + 1
    tres = f'[gd_resource type="SpriteFrames" load_steps={steps} format=3]\n\n' + "\n".join(ext_lines) + "\n\n" + "\n".join(sub_lines) + "\n[resource]\nanimations = [" + ", ".join(anim_blocks) + "]\n"
    tres_file = root / args.tres
    tres_file.parent.mkdir(parents=True, exist_ok=True)
    tres_file.write_text(tres, encoding="utf-8")

    # ---- passo 5: previa (1o frame de cada animacao, mesma linha do chao) ----
    cols = 4
    rows = (len(animations) + cols - 1) // cols
    thumb = 220
    k = thumb / cell_h
    preview = Image.new("RGBA", (cols * int(cell_w * k), rows * thumb), (40, 40, 48, 255))
    draw = ImageDraw.Draw(preview)
    for idx, anim in enumerate(animations):
        name = anim["name"]
        cell = strips[name].crop((0, 0, cell_w, cell_h)).resize((int(cell_w * k), thumb), Image.Resampling.LANCZOS)
        ox, oy = (idx % cols) * int(cell_w * k), (idx // cols) * thumb
        preview.alpha_composite(cell, (ox, oy))
        draw.line([(ox, oy + int(feet_y * k)), (ox + int(cell_w * k), oy + int(feet_y * k))], fill=(255, 80, 80, 255))
        draw.line([(ox + int(feet_x * k), oy), (ox + int(feet_x * k), oy + thumb)], fill=(80, 160, 255, 120))
        draw.text((ox + 4, oy + 4), name, fill=(255, 255, 255, 255))
    preview.save(out_dir / "preview.png")

    # ---- relatorio ----
    print(f"{'animacao':18s} {'celula original':>16s} {'altura':>7s} {'x alt':>6s} {'x massa':>8s} {'escala usada':>13s}")
    for anim in animations:
        name = anim["name"]
        cell, h, _ = stats[name]
        r_alt = f"{h / ref_h:.2f}" if ref_h and h else "-"
        r_mass = f"{mass_ratio[name]:.2f}" if mass_ratio[name] else "-"
        print(f"{name:18s} {cell:>16s} {h:>7.0f} {r_alt:>6s} {r_mass:>8s} {scales.get(name, 1.0):>13}")
    print(f"\n'x alt' = altura comparada a '{args.reference}' (a pose engana: espada erguida aumenta).")
    print(f"'x massa' = tamanho real do personagem comparado a '{args.reference}' (pixels opacos; bem menos sensivel a pose).")
    print(f"Celula nova de TODAS as animacoes: {cell_w}x{cell_h}, pes em ({feet_x}, {feet_y}).")

    ref_after = ref_h * float(scales.get(args.reference, 1.0))
    offset_for = lambda scale: args.feet_y / scale - (cell_h / 2 - PAD)
    if ref_after:
        suggested = args.body_height / ref_after
        print(f"Para o '{args.reference}' ter {args.body_height:.0f}px em jogo, a escala do AnimatedSprite2D deve ser ~{suggested:.3f}.")
        print("\nNO player.tscn, AnimatedSprite2D (use a escala sugerida; o Offset muda junto com ela):")
        print(f"  Sprite Frames = {args.tres}")
        print(f"  Scale  = ({suggested:.3f}, {suggested:.3f})")
        print(f"  Offset = (0, {offset_for(suggested):.2f})")
    else:
        print("\nNO player.tscn, AnimatedSprite2D:")
        print(f"  Sprite Frames = {args.tres}")
        print(f"  Scale  = ({args.base_scale}, {args.base_scale})")
        print(f"  Offset = (0, {offset_for(args.base_scale):.2f})")
    final_scale = suggested if ref_after else args.base_scale
    if args.apply:
        apply_to_tscn(tscn, "res://" + Path(args.tres).as_posix(), final_scale, offset_for(final_scale))
        print(f"\n--apply: {args.tscn} agora usa {args.tres}, Scale {final_scale:.3f} e Offset (0, {offset_for(final_scale):.2f}).")
        print("Abra a Godot, deixe importar as imagens novas e rode. Para desfazer: git checkout " + args.tscn)
    else:
        print("\nO script NAO mexeu no player.tscn. Para aplicar sozinho, rode de novo com --apply.")
    print(f"\nPrevia: {args.out}/preview.png (linha vermelha = chao, linha azul = centro dos pes)")


if __name__ == "__main__":
    main()
