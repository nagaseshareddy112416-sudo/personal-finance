import math
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

def create_brand_icon(size=1024):
    # High resolution master image
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Gradient background with squircle
    radius = int(size * 0.22)
    
    # Create gradient
    grad = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    g_draw = ImageDraw.Draw(grad)
    c_top = (5, 150, 105)      # #059669 Emerald Green
    c_bottom = (6, 78, 59)     # #064E3B Deep Forest Green
    
    for y in range(size):
        r = int(c_top[0] + (c_bottom[0] - c_top[0]) * (y / size))
        g = int(c_top[1] + (c_bottom[1] - c_top[1]) * (y / size))
        b = int(c_top[2] + (c_bottom[2] - c_top[2]) * (y / size))
        g_draw.line([(0, y), (size, y)], fill=(r, g, b, 255))

    # Mask for rounded rectangle
    mask = Image.new("L", (size, size), 0)
    m_draw = ImageDraw.Draw(mask)
    margin = int(size * 0.04)
    m_draw.rounded_rectangle([margin, margin, size - margin, size - margin], radius=radius, fill=255)
    
    # Composite squircle
    img.paste(grad, (0, 0), mask)
    
    # Subtle inner border glow
    border_draw = ImageDraw.Draw(img)
    border_draw.rounded_rectangle(
        [margin, margin, size - margin, size - margin],
        radius=radius,
        outline=(255, 255, 255, 45),
        width=int(size * 0.015)
    )

    # Draw Emblem: Minimalist Modern Financial Shield + Rupee Concept
    # Geometric White Glyph with Mint/Gold Accents
    cx, cy = size // 2, size // 2
    
    # Soft background circle in center for emblem contrast
    circle_rad = int(size * 0.32)
    emblem_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    e_draw = ImageDraw.Draw(emblem_layer)
    e_draw.ellipse([cx - circle_rad, cy - circle_rad, cx + circle_rad, cy + circle_rad], fill=(255, 255, 255, 20))
    img.alpha_composite(emblem_layer)

    # Draw stylized geometric wallet / rupee emblem
    glyph_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    g_draw2 = ImageDraw.Draw(glyph_layer)
    
    # Outer Wallet / Vault shape
    w_w = int(size * 0.44)
    w_h = int(size * 0.34)
    w_x0 = cx - w_w // 2
    w_y0 = cy - w_h // 2 - int(size * 0.02)
    w_x1 = w_x0 + w_w
    w_y1 = w_y0 + w_h
    w_rad = int(size * 0.06)
    
    # Main wallet body
    g_draw2.rounded_rectangle([w_x0, w_y0, w_x1, w_y1], radius=w_rad, fill=(255, 255, 255, 255))
    
    # Wallet front flap accent (mint/emerald tone)
    flap_h = int(w_h * 0.42)
    g_draw2.rounded_rectangle([w_x0, w_y0, w_x1, w_y0 + flap_h], radius=w_rad, fill=(240, 253, 244, 255))
    g_draw2.rectangle([w_x0, w_y0 + w_rad, w_x1, w_y0 + flap_h], fill=(240, 253, 244, 255))
    
    # Wallet Clasp
    clasp_w = int(size * 0.14)
    clasp_h = int(size * 0.12)
    clasp_x1 = w_x1 + int(size * 0.01)
    clasp_x0 = clasp_x1 - clasp_w
    clasp_y0 = cy - clasp_h // 2 - int(size * 0.02)
    clasp_y1 = clasp_y0 + clasp_h
    clasp_rad = int(clasp_h * 0.4)
    
    # Clasp shadow
    g_draw2.rounded_rectangle([clasp_x0 - 2, clasp_y0 + 4, clasp_x1, clasp_y1 + 4], radius=clasp_rad, fill=(0, 0, 0, 30))
    # Clasp body
    g_draw2.rounded_rectangle([clasp_x0, clasp_y0, clasp_x1, clasp_y1], radius=clasp_rad, fill=(16, 185, 129, 255))
    # Clasp metallic button
    btn_r = int(clasp_h * 0.22)
    btn_cx = clasp_x0 + int(clasp_w * 0.38)
    btn_cy = (clasp_y0 + clasp_y1) // 2
    g_draw2.ellipse([btn_cx - btn_r, btn_cy - btn_r, btn_cx + btn_r, btn_cy + btn_r], fill=(255, 255, 255, 255))
    
    # Stylized Rupee (₹) symbol on the front body
    # Center of left part of wallet
    r_cx = w_x0 + int(w_w * 0.38)
    r_cy = cy + int(size * 0.03)
    r_thick = int(size * 0.022)
    r_len = int(size * 0.08)
    
    # Two top horizontal bars
    g_draw2.rounded_rectangle([r_cx - r_len, r_cy - int(size*0.06), r_cx + r_len - int(size*0.01), r_cy - int(size*0.06) + r_thick], radius=r_thick//2, fill=(5, 150, 105, 255))
    g_draw2.rounded_rectangle([r_cx - r_len, r_cy - int(size*0.03), r_cx + r_len - int(size*0.02), r_cy - int(size*0.03) + r_thick], radius=r_thick//2, fill=(5, 150, 105, 255))
    
    # Vertical curve and diagonal stem of Rupee
    stem_x = r_cx - int(r_len * 0.5)
    g_draw2.rounded_rectangle([stem_x, r_cy - int(size*0.06), stem_x + r_thick, r_cy + int(size*0.02)], radius=r_thick//2, fill=(5, 150, 105, 255))
    
    # Rupee upper curve arc
    arc_box = [stem_x, r_cy - int(size*0.06), stem_x + int(size*0.08), r_cy]
    g_draw2.arc(arc_box, start=270, end=90, fill=(5, 150, 105, 255), width=r_thick)
    
    # Diagonal leg of Rupee
    diag_w = r_thick
    for step in range(int(size * 0.07)):
        px = stem_x + int(step * 0.8)
        py = r_cy + step
        g_draw2.ellipse([px, py, px + diag_w, py + diag_w], fill=(5, 150, 105, 255))

    img.alpha_composite(glyph_layer)
    return img

def main():
    print("Generating Master Brand Logo...")
    master = create_brand_icon(1024)
    
    # Create assets directories
    os.makedirs("d:/Finance/finance_app/assets/images", exist_ok=True)
    master.save("d:/Finance/finance_app/assets/images/app_logo.png", "PNG")
    print("Saved d:/Finance/finance_app/assets/images/app_logo.png")
    
    # Android launcher icons
    android_res = "d:/Finance/finance_app/android/app/src/main/res"
    densities = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    
    for folder, dim in densities.items():
        out_dir = os.path.join(android_res, folder)
        os.makedirs(out_dir, exist_ok=True)
        out_path = os.path.join(out_dir, "ic_launcher.png")
        resized = master.resize((dim, dim), Image.Resampling.LANCZOS)
        resized.save(out_path, "PNG")
        print(f"Generated {out_path} ({dim}x{dim})")

    # Web icons & favicon
    web_dir = "d:/Finance/finance_app/web"
    favicon = master.resize((32, 32), Image.Resampling.LANCZOS)
    favicon.save(os.path.join(web_dir, "favicon.png"), "PNG")
    print("Generated web/favicon.png (32x32)")
    
    web_icons = {
        "icons/Icon-192.png": 192,
        "icons/Icon-512.png": 512,
        "icons/Icon-maskable-192.png": 192,
        "icons/Icon-maskable-512.png": 512,
    }
    for rel_path, dim in web_icons.items():
        w_path = os.path.join(web_dir, rel_path)
        os.makedirs(os.path.dirname(w_path), exist_ok=True)
        w_icon = master.resize((dim, dim), Image.Resampling.LANCZOS)
        w_icon.save(w_path, "PNG")
        print(f"Generated web/{rel_path} ({dim}x{dim})")

if __name__ == "__main__":
    main()
