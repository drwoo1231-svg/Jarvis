// The green portal: a swirling ellipse of goo (intro, scene wipes, flourishes).

final int[] PORTAL_RINGS = { #145E18, #23862A, #3DBB3C, #7CFF6B, #C8FF9C, #74E46A, #2F9C31, #176A1B, #0C3F0F };
final float PORTAL_RIM_MIN = 0.92;   // the rim's smallest radius (1 - 0.045 - 0.03, less the 48-gon chords)
final float PORTAL_CHURN = 0.043;    // how far a liquid layer drifts off-centre (0.03 * sqrt(2))

// the window's farthest corner from (cx, cy), in units of the ellipse radii (+ 2 px of antialiasing)
float windowReach(float cx, float cy, float rx, float ry) {
  return sqrt(sq(max(cx, W - cx) / rx) + sq(max(cy, H - cy) / ry)) + 2 / min(rx, ry);
}

// the 7 soft glow rings of a portal, pre-blended (they don't spin, so they never change)
HashMap<String, PImage> GLOWS = new HashMap<String, PImage>();

PImage glowImage(float rx, float ry, float a) {
  String k = rx + "x" + ry + "@" + a;
  PImage img = GLOWS.get(k);
  if (img == null) {
    int gw = 2 * ceil(rx * 1.49 + 2), gh = 2 * ceil(ry * 1.49 + 2);
    PGraphics pg = createGraphics(gw, gh);
    pg.beginDraw();
    pg.clear();
    pg.noStroke();
    for (int i = 7; i >= 1; i--) {
      pg.fill(120, 255, 90, a * 0.045);
      pg.ellipse(gw / 2, gh / 2, rx * 2 * (1 + i * 0.07), ry * 2 * (1 + i * 0.07));
    }
    pg.endDraw();
    img = pg.get();
    pg.dispose();
    GLOWS.put(k, img);
  }
  return img;
}

void drawPortal(float cx, float cy, float rx, float ry, float spin, float a) {
  if (rx < 1) return;
  noStroke();
  // The scene wipe grows past the window: skip what an opaque layer already hides
  // (big translucent fills are the slowest thing JAVA2D does). Only for the
  // screen-space wipe (rx > W / 2); the result looks the same.
  float reach = rx > W / 2 ? windowReach(cx, cy, rx, ry) : 1e9;
  int first = 1;                                   // first liquid layer that can still be seen
  boolean rimCovers = a >= 255 && reach <= PORTAL_RIM_MIN;
  if (rimCovers) {
    for (int i = PORTAL_RINGS.length - 1; i >= 1; i--) {
      if (reach <= 1 - i / (float) PORTAL_RINGS.length - PORTAL_CHURN) {
        first = i;
        break;
      }
    }
  } else if (a < 255) {
    // faint background portals keep their size: blend their glow once, then reuse it
    PImage gi = glowImage(rx, ry, a);
    imageMode(CORNER);
    image(gi, cx - gi.width / 2, cy - gi.height / 2);
  } else {
    // glow: rings that contain the whole window are one flat tint
    int ringA = (int) (a * 0.045), flat = 0;
    for (int i = 7; i >= 1 && reach <= 1 + i * 0.07; i--) flat++;
    if (flat > 0) {
      fill(120, 255, 90, round(255 * (1 - pow(1 - ringA / 255.0, flat))));
      rect(0, 0, W, H);
    }
    for (int i = 7 - flat; i >= 1; i--) {
      fill(120, 255, 90, a * 0.045);
      ellipse(cx, cy, rx * 2 * (1 + i * 0.07), ry * 2 * (1 + i * 0.07));
    }
  }
  // wobbling rim
  if (first == 1) {
    fill(PORTAL_RINGS[0], a);
    beginShape();
    for (int i = 0; i < 48; i++) {
      float t = TWO_PI * i / 48;
      float w = 1 + 0.045 * sin(t * 5 + spin * 2) + 0.03 * sin(t * 9 - spin * 3);
      vertex(cx + cos(t) * rx * w, cy + sin(t) * ry * w);
    }
    endShape(CLOSE);
  }
  // liquid layers, each a little off-centre so it churns
  for (int i = first; i < PORTAL_RINGS.length; i++) {
    float k = 1 - i / (float) PORTAL_RINGS.length;
    float ox = sin(spin * 1.3 + i) * rx * 0.03, oy = cos(spin * 1.1 + i * 2) * ry * 0.03;
    fill(PORTAL_RINGS[i], a);
    ellipse(cx + ox, cy + oy, rx * 2 * k, ry * 2 * k);
  }
  // spiral arms
  noFill();
  for (int arm = 0; arm < 6; arm++) {
    stroke(arm % 2 == 0 ? #D8FFB8 : #2E8B30, a * (arm % 2 == 0 ? 0.75 : 0.6));
    strokeWeight(max(1, rx * 0.025));
    beginShape();
    for (float t = 0.06; t <= 0.95; t += 0.03) {
      float ang = spin * 1.6 + arm * TWO_PI / 6 + t * 5.5;
      vertex(cx + cos(ang) * rx * t, cy + sin(ang) * ry * t);
    }
    endShape();
  }
  noStroke();
  fill(#E9FFD6, a * 0.8);
  ellipse(cx, cy, rx * 0.16, ry * 0.16);
}

// a portal that opens / closes over time (used in the intro)
class PortalFx {
  float x, y, rx, ry, open, target;

  PortalFx(float x, float y, float rx, float ry) {
    this.x = x;
    this.y = y;
    this.rx = rx;
    this.ry = ry;
  }

  void update(float dt) {
    open += (target - open) * min(1, dt * 6);
  }

  void draw() {
    float k = open < 0.01 ? 0 : open * (1 + 0.04 * sin(T * 9));
    drawPortal(x, y, rx * k, ry * k, T * 2.2, 255);
  }
}
