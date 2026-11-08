import React from "react";
import {
  AbsoluteFill,
  Audio,
  interpolate,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";

export const Reel1: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  // Helper for spring animations
  const sp = (startFrame: number, config?: { damping?: number; mass?: number; stiffness?: number }) => {
    return spring({
      frame: frame - startFrame,
      fps,
      config: config || { damping: 12, mass: 0.6, stiffness: 100 },
    });
  };

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#07090E",
        color: "#FFFFFF",
        fontFamily: "'Plus Jakarta Sans', system-ui, -apple-system, sans-serif",
        overflow: "hidden",
      }}
    >
      {/* ========================================================================= */}
      {/* AUDIO TRACKS                                                              */}
      {/* ========================================================================= */}
      <Audio src={staticFile("audio/voiceover.mp3")} volume={1.0} />
      
      {/* Sound Effects timed to key storyboard beats */}
      <Audio src={staticFile("sfx/impact-bass-1.mp3")} startFrom={0} volume={0.6} />
      {frame >= 120 && frame < 180 && (
        <Audio src={staticFile("sfx/whoosh-short.mp3")} startFrom={0} volume={0.4} />
      )}
      {frame >= 360 && frame < 420 && (
        <Audio src={staticFile("sfx/whoosh-short.mp3")} startFrom={0} volume={0.5} />
      )}
      {frame >= 470 && frame < 530 && (
        <Audio src={staticFile("sfx/pop.mp3")} startFrom={0} volume={0.6} />
      )}
      {frame >= 680 && frame < 740 && (
        <Audio src={staticFile("sfx/click.mp3")} startFrom={0} volume={0.5} />
      )}
      {frame >= 780 && frame < 840 && (
        <Audio src={staticFile("sfx/sparkle.mp3")} startFrom={0} volume={0.5} />
      )}
      {frame >= 870 && frame < 930 && (
        <Audio src={staticFile("sfx/impact-bass-1.mp3")} startFrom={0} volume={0.7} />
      )}

      {/* ========================================================================= */}
      {/* AMBIENT BACKGROUND GLOWS                                                  */}
      {/* ========================================================================= */}
      <div
        style={{
          position: "absolute",
          top: -200,
          left: -150,
          width: 700,
          height: 700,
          borderRadius: "50%",
          background: "radial-gradient(circle, rgba(99,102,241,0.2) 0%, rgba(0,0,0,0) 70%)",
          filter: "blur(60px)",
        }}
      />
      <div
        style={{
          position: "absolute",
          bottom: -200,
          right: -150,
          width: 700,
          height: 700,
          borderRadius: "50%",
          background: "radial-gradient(circle, rgba(245,158,11,0.15) 0%, rgba(0,0,0,0) 70%)",
          filter: "blur(70px)",
        }}
      />

      {/* Subtle Grid Lines Overlay */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          backgroundImage:
            "linear-gradient(rgba(255,255,255,0.03) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.03) 1px, transparent 1px)",
          backgroundSize: "60px 60px",
          opacity: 0.6,
        }}
      />

      {/* Top Permanent Branding Badge */}
      <div
        style={{
          position: "absolute",
          top: 70,
          left: 60,
          right: 60,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          zIndex: 50,
        }}
      >
        <div
          style={{
            display: "flex",
            alignItems: "center",
            gap: 14,
            background: "rgba(15, 23, 42, 0.85)",
            backdropFilter: "blur(12px)",
            padding: "10px 20px",
            borderRadius: 24,
            border: "1px solid rgba(255,255,255,0.1)",
          }}
        >
          <div
            style={{
              width: 32,
              height: 32,
              borderRadius: 10,
              background: "linear-gradient(135deg, #4F46E5, #7C3AED)",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              fontWeight: 800,
              fontSize: 16,
              color: "#FFF",
            }}
          >
            PG
          </div>
          <span style={{ fontSize: 18, fontWeight: 700, color: "#F8FAFC", letterSpacing: "-0.02em" }}>
            White-Label Operations
          </span>
        </div>

        <div
          style={{
            background: "rgba(245, 158, 11, 0.15)",
            border: "1px solid rgba(245, 158, 11, 0.4)",
            color: "#F59E0B",
            padding: "8px 18px",
            borderRadius: 20,
            fontSize: 14,
            fontWeight: 800,
            fontFamily: "monospace",
          }}
        >
          DELHI NCR
        </div>
      </div>

      {/* ========================================================================= */}
      {/* SCENE 1: HOOK — GURUGRAM 3 PGs (Frames 0 to 120 | 0.0s - 4.0s)           */}
      {/* ========================================================================= */}
      {frame < 120 && (
        <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 60 }}>
          {/* Main Kinetic Question */}
          <div
            style={{
              textAlign: "center",
              transform: `scale(${interpolate(frame, [0, 20], [0.85, 1], { extrapolateRight: "clamp" })})`,
              opacity: interpolate(frame, [0, 15], [0, 1], { extrapolateRight: "clamp" }),
              marginBottom: 40,
            }}
          >
            <div
              style={{
                fontSize: 42,
                fontWeight: 800,
                color: "#E2E8F0",
                textTransform: "uppercase",
                letterSpacing: "0.05em",
                marginBottom: 8,
              }}
            >
              GURUGRAM MEIN
            </div>
            <div
              style={{
                fontSize: 78,
                fontWeight: 900,
                color: "#F59E0B",
                textShadow: "0 0 40px rgba(245,158,11,0.5)",
                letterSpacing: "-0.03em",
                lineHeight: 1.05,
              }}
            >
              AAPKE 3 PG HAIN?
            </div>
          </div>

          {/* 3 Floating Property Cards Popping In Rapidly */}
          <div style={{ width: "100%", display: "flex", flexDirection: "column", gap: 18, maxWidth: 860 }}>
            {[
              { name: "Sector 14 Branch", beds: "40 Beds", delay: 10, color: "#6366F1" },
              { name: "DLF Phase 3 Branch", beds: "45 Beds", delay: 25, color: "#10B981" },
              { name: "Sector 62 Noida", beds: "35 Beds", delay: 40, color: "#EC4899" },
            ].map((p, i) => {
              const val = sp(p.delay);
              return (
                <div
                  key={i}
                  style={{
                    transform: `translateY(${(1 - val) * 80}px) scale(${val})`,
                    opacity: val,
                    background: "rgba(15, 23, 42, 0.9)",
                    border: `1.5px solid ${p.color}`,
                    borderRadius: 24,
                    padding: "24px 32px",
                    display: "flex",
                    justifyContent: "space-between",
                    alignItems: "center",
                    boxShadow: `0 12px 30px rgba(0,0,0,0.5), 0 0 20px ${p.color}33`,
                  }}
                >
                  <div style={{ display: "flex", alignItems: "center", gap: 18 }}>
                    <div
                      style={{
                        width: 44,
                        height: 44,
                        borderRadius: 14,
                        background: `${p.color}22`,
                        display: "flex",
                        alignItems: "center",
                        justifyContent: "center",
                        fontSize: 22,
                      }}
                    >
                      📍
                    </div>
                    <div>
                      <div style={{ fontSize: 26, fontWeight: 700, color: "#FFFFFF" }}>{p.name}</div>
                      <div style={{ fontSize: 16, color: "#94A3B8" }}>NCR Multi-Property</div>
                    </div>
                  </div>
                  <div
                    style={{
                      background: p.color,
                      color: "#FFFFFF",
                      padding: "8px 20px",
                      borderRadius: 14,
                      fontSize: 18,
                      fontWeight: 800,
                      fontFamily: "monospace",
                    }}
                  >
                    {p.beds}
                  </div>
                </div>
              );
            })}
          </div>

          {/* Subtitle Banner */}
          <div
            style={{
              marginTop: 40,
              opacity: interpolate(frame, [60, 80], [0, 1], { extrapolateRight: "clamp" }),
              fontSize: 24,
              fontWeight: 600,
              color: "#94A3B8",
              textAlign: "center",
            }}
          >
            Kya teeno ka hisaab <span style={{ color: "#38BDF8", fontWeight: 700 }}>ek screen par</span> dikhta hai?
          </div>
        </AbsoluteFill>
      )}

      {/* ========================================================================= */}
      {/* SCENE 2: THE CHAOS & DISCONNECTED OPERATIONS (Frames 120 - 360 | 4s-12s) */}
      {/* ========================================================================= */}
      {frame >= 120 && frame < 360 && (
        <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 60 }}>
          <div style={{ textAlign: "center", marginBottom: 36 }}>
            <div
              style={{
                fontSize: 22,
                fontWeight: 800,
                color: "#EF4444",
                letterSpacing: "0.1em",
                textTransform: "uppercase",
              }}
            >
              THE DAILY NCR HEADACHE
            </div>
            <div
              style={{
                fontSize: 54,
                fontWeight: 900,
                color: "#FFFFFF",
                letterSpacing: "-0.02em",
                marginTop: 6,
              }}
            >
              ALAG CARETAKER. <span style={{ color: "#F59E0B" }}>ALAG MESS.</span>
            </div>
          </div>

          {/* Floating Stacks of Chaos */}
          <div style={{ width: "100%", maxWidth: 840, display: "flex", flexDirection: "column", gap: 20 }}>
            {/* WhatsApp Caretaker 1 Card */}
            <div
              style={{
                background: "rgba(30, 41, 59, 0.95)",
                border: "1px solid rgba(239, 68, 68, 0.4)",
                borderRadius: 24,
                padding: "24px 28px",
                display: "flex",
                alignItems: "center",
                justifyContent: "space-between",
                transform: `translateX(${interpolate(frame, [120, 150], [-80, 0], { extrapolateRight: "clamp" })}px)`,
                opacity: interpolate(frame, [120, 140], [0, 1], { extrapolateRight: "clamp" }),
              }}
            >
              <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
                <div
                  style={{
                    width: 48,
                    height: 48,
                    borderRadius: 24,
                    background: "#22C55E",
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "center",
                    fontSize: 24,
                  }}
                >
                  💬
                </div>
                <div>
                  <div style={{ fontSize: 22, fontWeight: 700, color: "#FFF" }}>Ram Singh (Sec 14 Caretaker)</div>
                  <div style={{ fontSize: 16, color: "#CBD5E1", marginTop: 4 }}>
                    "Bhaiya Room 202 ka meter photo bheja hai, bill split kar do"
                  </div>
                </div>
              </div>
              <span style={{ fontSize: 13, color: "#F87171", fontWeight: 700 }}>UNCONFIRMED</span>
            </div>

            {/* UPI Screenshot Mess Card */}
            <div
              style={{
                background: "rgba(30, 41, 59, 0.95)",
                border: "1px solid rgba(245, 158, 11, 0.4)",
                borderRadius: 24,
                padding: "24px 28px",
                display: "flex",
                alignItems: "center",
                justifyContent: "space-between",
                transform: `translateX(${interpolate(frame, [180, 210], [80, 0], { extrapolateRight: "clamp" })}px)`,
                opacity: interpolate(frame, [180, 200], [0, 1], { extrapolateRight: "clamp" }),
              }}
            >
              <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
                <div
                  style={{
                    width: 48,
                    height: 48,
                    borderRadius: 24,
                    background: "#F59E0B",
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "center",
                    fontSize: 24,
                  }}
                >
                  📸
                </div>
                <div>
                  <div style={{ fontSize: 22, fontWeight: 700, color: "#FFF" }}>14 Scrambled Screenshots</div>
                  <div style={{ fontSize: 16, color: "#CBD5E1", marginTop: 4 }}>
                    "Bhaiya rent bhej diya" — Register mein match kaun karega?
                  </div>
                </div>
              </div>
              <span style={{ fontSize: 13, color: "#FBBF24", fontWeight: 700 }}>VERIFICATION PENDING</span>
            </div>

            {/* Overdue Complaint Card */}
            <div
              style={{
                background: "rgba(30, 41, 59, 0.95)",
                border: "1.5px solid #EF4444",
                borderRadius: 24,
                padding: "24px 28px",
                display: "flex",
                alignItems: "center",
                justifyContent: "space-between",
                transform: `scale(${interpolate(frame, [240, 260], [0.9, 1], { extrapolateRight: "clamp" })})`,
                opacity: interpolate(frame, [240, 255], [0, 1], { extrapolateRight: "clamp" }),
              }}
            >
              <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
                <div
                  style={{
                    width: 48,
                    height: 48,
                    borderRadius: 24,
                    background: "#EF4444",
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "center",
                    fontSize: 24,
                  }}
                >
                  ⚠️
                </div>
                <div>
                  <div style={{ fontSize: 22, fontWeight: 700, color: "#FFF" }}>Room 302: Geyser Element Fused</div>
                  <div style={{ fontSize: 16, color: "#FCA5A5", marginTop: 4 }}>
                    DLF Phase 3 • 28 Hours Unresolved • Caretaker: Vikas
                  </div>
                </div>
              </div>
              <span style={{ fontSize: 13, color: "#EF4444", fontWeight: 800 }}>ESCALATED</span>
            </div>
          </div>

          <div
            style={{
              marginTop: 48,
              fontSize: 32,
              fontWeight: 800,
              color: "#FFFFFF",
              textAlign: "center",
              opacity: interpolate(frame, [290, 310], [0, 1], { extrapolateRight: "clamp" }),
            }}
          >
            Lekin Owner ko sabka status <span style={{ color: "#EF4444" }}>ek saath kahan dikhe?</span>
          </div>
        </AbsoluteFill>
      )}

      {/* ========================================================================= */}
      {/* SCENE 3: THE BRANDED SYSTEM (Frames 360 - 450 | 12s - 15s)                */}
      {/* ========================================================================= */}
      {frame >= 360 && frame < 450 && (
        <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 60 }}>
          <div
            style={{
              textAlign: "center",
              transform: `scale(${interpolate(frame, [360, 390], [0.85, 1], { extrapolateRight: "clamp" })})`,
            }}
          >
            <div
              style={{
                display: "inline-block",
                padding: "10px 28px",
                borderRadius: 30,
                background: "rgba(16, 185, 129, 0.15)",
                border: "1.5px solid #10B981",
                color: "#10B981",
                fontSize: 20,
                fontWeight: 800,
                letterSpacing: "0.08em",
                textTransform: "uppercase",
                marginBottom: 20,
              }}
            >
              THE SOLUTION
            </div>
            <div
              style={{
                fontSize: 72,
                fontWeight: 900,
                lineHeight: 1.1,
                color: "#FFFFFF",
                letterSpacing: "-0.03em",
              }}
            >
              AAPKE PG KE NAAM KA <br />
              <span style={{ color: "#6366F1", textShadow: "0 0 50px rgba(99,102,241,0.6)" }}>
                OWN BRANDED APP
              </span>
            </div>
            <p style={{ fontSize: 24, color: "#94A3B8", marginTop: 24, maxWidth: 700, margin: "24px auto 0" }}>
              Caretaker, Tenant aur Owner — teeno ka sync ek hi system mein.
            </p>
          </div>
        </AbsoluteFill>
      )}

      {/* ========================================================================= */}
      {/* SCENE 4: CARETAKER WORKFLOW (Frames 450 - 660 | 15s - 22s)                */}
      {/* ========================================================================= */}
      {frame >= 450 && frame < 660 && (
        <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 60 }}>
          {/* Top Label */}
          <div
            style={{
              fontSize: 20,
              fontWeight: 800,
              color: "#818CF8",
              textTransform: "uppercase",
              letterSpacing: "0.08em",
              marginBottom: 12,
            }}
          >
            STEP 1 • CARETAKER DAILY OPERATIONS
          </div>
          <div
            style={{
              fontSize: 52,
              fontWeight: 900,
              color: "#FFF",
              letterSpacing: "-0.02em",
              marginBottom: 36,
              textAlign: "center",
            }}
          >
            Sub-Meter Reading & <span style={{ color: "#F59E0B" }}>Auto-Split</span>
          </div>

          {/* Interactive Card Mockup */}
          <div
            style={{
              width: "100%",
              maxWidth: 820,
              background: "#0F172A",
              border: "1.5px solid rgba(99, 102, 241, 0.4)",
              borderRadius: 32,
              padding: 36,
              boxShadow: "0 25px 60px rgba(0,0,0,0.6), 0 0 40px rgba(99,102,241,0.2)",
            }}
          >
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 24 }}>
              <div>
                <div style={{ fontSize: 26, fontWeight: 800, color: "#FFF" }}>Room 202 (Sector 14)</div>
                <div style={{ fontSize: 16, color: "#94A3B8" }}>2-Sharing AC Room • Rate: ₹10/Unit</div>
              </div>
              <div
                style={{
                  background: "rgba(34, 197, 94, 0.15)",
                  color: "#22C55E",
                  border: "1px solid #22C55E",
                  padding: "6px 16px",
                  borderRadius: 12,
                  fontSize: 14,
                  fontWeight: 800,
                }}
              >
                PHOTO VERIFIED
              </div>
            </div>

            <div
              style={{
                background: "#020617",
                borderRadius: 20,
                padding: 24,
                border: "1px solid rgba(255,255,255,0.08)",
                display: "grid",
                gridTemplateColumns: "1fr 1fr 1fr",
                gap: 16,
                textAlign: "center",
                marginBottom: 24,
              }}
            >
              <div>
                <div style={{ fontSize: 14, color: "#94A3B8" }}>Previous Reading</div>
                <div style={{ fontSize: 28, fontWeight: 800, color: "#E2E8F0", marginTop: 4 }}>1,240</div>
              </div>
              <div>
                <div style={{ fontSize: 14, color: "#94A3B8" }}>New Reading</div>
                <div style={{ fontSize: 28, fontWeight: 800, color: "#38BDF8", marginTop: 4 }}>1,380</div>
              </div>
              <div>
                <div style={{ fontSize: 14, color: "#94A3B8" }}>Consumed</div>
                <div style={{ fontSize: 28, fontWeight: 800, color: "#F59E0B", marginTop: 4 }}>140 Units</div>
              </div>
            </div>

            {/* Split Output Highlight */}
            <div
              style={{
                background: "linear-gradient(135deg, rgba(99,102,241,0.2), rgba(16,185,129,0.15))",
                border: "1.5px solid #10B981",
                borderRadius: 20,
                padding: "20px 28px",
                display: "flex",
                justifyContent: "space-between",
                alignItems: "center",
              }}
            >
              <div>
                <div style={{ fontSize: 15, color: "#CBD5E1" }}>Total Bill (140 × ₹10): ₹1,400</div>
                <div style={{ fontSize: 28, fontWeight: 900, color: "#10B981", marginTop: 4 }}>
                  ₹700 / Roommate
                </div>
              </div>
              <div
                style={{
                  background: "#10B981",
                  color: "#000",
                  fontWeight: 800,
                  fontSize: 15,
                  padding: "10px 20px",
                  borderRadius: 14,
                }}
              >
                Submitted to Owner ✓
              </div>
            </div>
          </div>
        </AbsoluteFill>
      )}

      {/* ========================================================================= */}
      {/* SCENE 5: OWNER CONTROL TOWER (Frames 660 - 870 | 22s - 29s)               */}
      {/* ========================================================================= */}
      {frame >= 660 && frame < 870 && (
        <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 60 }}>
          <div
            style={{
              fontSize: 20,
              fontWeight: 800,
              color: "#F59E0B",
              textTransform: "uppercase",
              letterSpacing: "0.08em",
              marginBottom: 10,
            }}
          >
            STEP 2 • OWNER CONTROL TOWER
          </div>
          <div
            style={{
              fontSize: 52,
              fontWeight: 900,
              color: "#FFF",
              letterSpacing: "-0.02em",
              marginBottom: 32,
              textAlign: "center",
            }}
          >
            Ek Screen Par <span style={{ color: "#38BDF8" }}>Saare PGs Ka Status</span>
          </div>

          {/* Owner Dashboard Mockup Card */}
          <div
            style={{
              width: "100%",
              maxWidth: 860,
              background: "#0F172A",
              border: "1.5px solid rgba(56, 189, 248, 0.4)",
              borderRadius: 32,
              padding: 32,
              boxShadow: "0 25px 60px rgba(0,0,0,0.6)",
            }}
          >
            {/* Property Pills */}
            <div style={{ display: "flex", gap: 12, marginBottom: 24, overflow: "hidden" }}>
              <div
                style={{
                  background: "#4F46E5",
                  color: "#FFF",
                  fontWeight: 800,
                  padding: "10px 22px",
                  borderRadius: 16,
                  fontSize: 16,
                }}
              >
                All 3 PGs (120 Beds)
              </div>
              <div
                style={{
                  background: "rgba(255,255,255,0.06)",
                  color: "#94A3B8",
                  fontWeight: 600,
                  padding: "10px 18px",
                  borderRadius: 16,
                  fontSize: 16,
                }}
              >
                Sector 14 (40B)
              </div>
              <div
                style={{
                  background: "rgba(255,255,255,0.06)",
                  color: "#94A3B8",
                  fontWeight: 600,
                  padding: "10px 18px",
                  borderRadius: 16,
                  fontSize: 16,
                }}
              >
                DLF Phase 3 (45B)
              </div>
            </div>

            {/* Reconciled Financial Overview */}
            <div
              style={{
                display: "grid",
                gridTemplateColumns: "1fr 1fr 1fr",
                gap: 18,
                marginBottom: 24,
              }}
            >
              <div
                style={{
                  background: "#020617",
                  padding: 20,
                  borderRadius: 20,
                  border: "1px solid rgba(255,255,255,0.06)",
                }}
              >
                <div style={{ fontSize: 13, color: "#94A3B8" }}>Occupancy</div>
                <div style={{ fontSize: 30, fontWeight: 900, color: "#FFF", marginTop: 4 }}>108 / 120</div>
                <div style={{ fontSize: 13, color: "#10B981", marginTop: 4 }}>12 Vacant Beds</div>
              </div>

              <div
                style={{
                  background: "#020617",
                  padding: 20,
                  borderRadius: 20,
                  border: "1px solid rgba(255,255,255,0.06)",
                }}
              >
                <div style={{ fontSize: 13, color: "#94A3B8" }}>Rent Received</div>
                <div style={{ fontSize: 30, fontWeight: 900, color: "#10B981", marginTop: 4 }}>₹9,49,000</div>
                <div style={{ fontSize: 13, color: "#64748B", marginTop: 4 }}>94 Beds Cleared</div>
              </div>

              <div
                style={{
                  background: "#020617",
                  padding: 20,
                  borderRadius: 20,
                  border: "1px solid rgba(255,255,255,0.06)",
                }}
              >
                <div style={{ fontSize: 13, color: "#94A3B8" }}>Rent Pending</div>
                <div style={{ fontSize: 30, fontWeight: 900, color: "#F43F5E", marginTop: 4 }}>₹1,41,000</div>
                <div style={{ fontSize: 13, color: "#F43F5E", marginTop: 4 }}>14 Pending</div>
              </div>
            </div>

            {/* 1-Tap Acknowledge Action Card */}
            <div
              style={{
                background: "rgba(30, 41, 59, 0.8)",
                border: "1.5px solid #22C55E",
                borderRadius: 20,
                padding: "16px 24px",
                display: "flex",
                justifyContent: "space-between",
                alignItems: "center",
              }}
            >
              <div>
                <div style={{ fontSize: 16, fontWeight: 700, color: "#FFF" }}>
                  Aman Kumar (Room 202-B • ₹7,700)
                </div>
                <div style={{ fontSize: 13, color: "#94A3B8" }}>UTR: 849204819283 • Direct Bank UPI</div>
              </div>
              <div
                style={{
                  background: "#22C55E",
                  color: "#000",
                  fontWeight: 800,
                  fontSize: 15,
                  padding: "10px 22px",
                  borderRadius: 14,
                  display: "flex",
                  alignItems: "center",
                  gap: 8,
                }}
              >
                <span>✓</span> Acknowledge & Send Receipt
              </div>
            </div>
          </div>
        </AbsoluteFill>
      )}

      {/* ========================================================================= */}
      {/* SCENE 6: HIGH-CONVERSION CTA (Frames 870 to 1160 | 29s - 38.6s)           */}
      {/* ========================================================================= */}
      {frame >= 870 && (
        <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: 60 }}>
          <div
            style={{
              textAlign: "center",
              transform: `scale(${interpolate(frame, [870, 900], [0.9, 1], { extrapolateRight: "clamp" })})`,
            }}
          >
            <div
              style={{
                fontSize: 22,
                fontWeight: 800,
                color: "#10B981",
                letterSpacing: "0.15em",
                textTransform: "uppercase",
                marginBottom: 16,
              }}
            >
              LIVE INTERACTIVE DEMO
            </div>

            <div
              style={{
                fontSize: 68,
                fontWeight: 900,
                lineHeight: 1.1,
                color: "#FFFFFF",
                letterSpacing: "-0.03em",
                marginBottom: 24,
              }}
            >
              YOUR PG. <br />
              YOUR BRAND. <br />
              <span style={{ color: "#F59E0B" }}>YOUR CONTROL.</span>
            </div>

            <p style={{ fontSize: 24, color: "#94A3B8", maxWidth: 650, margin: "0 auto 36px" }}>
              Apne PG ke naam aur branding ke saath live mobile app demo dekhne ke liye:
            </p>

            {/* Glowing DM Button */}
            <div
              style={{
                display: "inline-flex",
                alignItems: "center",
                gap: 18,
                background: "linear-gradient(135deg, #F59E0B, #D97706)",
                color: "#000000",
                fontSize: 36,
                fontWeight: 900,
                padding: "20px 48px",
                borderRadius: 28,
                boxShadow: "0 20px 50px rgba(245, 158, 11, 0.5)",
                transform: `scale(${1 + Math.sin(frame * 0.15) * 0.04})`,
              }}
            >
              <span>DM KAREIN</span>
              <span
                style={{
                  background: "#000",
                  color: "#FFF",
                  padding: "4px 18px",
                  borderRadius: 14,
                  fontSize: 32,
                }}
              >
                'DEMO'
              </span>
            </div>

            <div
              style={{
                marginTop: 40,
                fontSize: 16,
                color: "#64748B",
                fontWeight: 600,
                letterSpacing: "0.05em",
              }}
            >
              GURUGRAM • NOIDA • DELHI NCR
            </div>
          </div>
        </AbsoluteFill>
      )}

      {/* ========================================================================= */}
      {/* BOTTOM FLOATING KINETIC CAPTION SUBTITLES (Safe Zone: Bottom 280px)        */}
      {/* ========================================================================= */}
      <div
        style={{
          position: "absolute",
          bottom: 120,
          left: 60,
          right: 60,
          textAlign: "center",
          zIndex: 60,
        }}
      >
        <CaptionSubtitle frame={frame} />
      </div>
    </AbsoluteFill>
  );
};

// =============================================================================
// SUBTITLE COMPONENT SYNCHRONIZED WITH MASTER AUDIO TIMESTAMPS
// =============================================================================
const CaptionSubtitle: React.FC<{ frame: number }> = ({ frame }) => {
  // Sentence and phrase markers synchronized with reel1_sentence_boundaries.json
  // Total duration: ~1150 frames (38.3s @ 30fps)
  const captions: Array<{ start: number; end: number; words: Array<{ text: string; highlight?: boolean }> }> = [
    {
      start: 0,
      end: 90,
      words: [{ text: "Gurugram mein" }, { text: "aapke 3 PG hain?", highlight: true }],
    },
    {
      start: 90,
      end: 240,
      words: [{ text: "Rent, Occupancy, Complaints" }, { text: "ek hi jagah?", highlight: true }],
    },
    {
      start: 240,
      end: 350,
      words: [{ text: "Har PG ka" }, { text: "alag caretaker", highlight: true }, { text: "alag WhatsApp" }],
    },
    {
      start: 350,
      end: 450,
      words: [{ text: "Lekin owner ko sabka status" }, { text: "ek saath kahan dikhe?", highlight: true }],
    },
    {
      start: 450,
      end: 560,
      words: [{ text: "Isliye har PG ke liye" }, { text: "apna branded app", highlight: true }],
    },
    {
      start: 560,
      end: 670,
      words: [{ text: "Caretaker sub-meter karega" }, { text: "auto-split ₹10/unit", highlight: true }],
    },
    {
      start: 670,
      end: 780,
      words: [{ text: "Tenant karega" }, { text: "Direct Bank UPI", highlight: true }, { text: "bill clear" }],
    },
    {
      start: 780,
      end: 890,
      words: [{ text: "Aur aap 1 dashboard se" }, { text: "apne saare PG monitor karenge", highlight: true }],
    },
    {
      start: 890,
      end: 1010,
      words: [{ text: "Rent pending ya complaints?" }, { text: "Sabka status ek jagah", highlight: true }],
    },
    {
      start: 1010,
      end: 1160,
      words: [{ text: "Branded app dekhna chahte hain?" }, { text: "DM karein 'DEMO'", highlight: true }],
    },
  ];

  const current = captions.find((c) => frame >= c.start && frame < c.end);
  if (!current) return null;

  return (
    <div
      style={{
        display: "inline-block",
        background: "rgba(0, 0, 0, 0.8)",
        backdropFilter: "blur(10px)",
        padding: "14px 28px",
        borderRadius: 20,
        border: "1px solid rgba(255,255,255,0.15)",
        boxShadow: "0 10px 30px rgba(0,0,0,0.6)",
      }}
    >
      <div style={{ display: "flex", gap: 10, justifyContent: "center", alignItems: "center" }}>
        {current.words.map((w, idx) => (
          <span
            key={idx}
            style={{
              fontSize: 32,
              fontWeight: 800,
              color: w.highlight ? "#F59E0B" : "#FFFFFF",
              textShadow: w.highlight ? "0 0 20px rgba(245,158,11,0.5)" : "none",
            }}
          >
            {w.text}
          </span>
        ))}
      </div>
    </div>
  );
};
