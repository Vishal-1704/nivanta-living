import asyncio
import edge_tts
import os

SCRIPT_TEXT = (
    "Gurugram mein aapke teen PG hain? "
    "Kya teenon ka rent, occupancy aur complaints ek hi jagah dekh paate hain? "
    "Har PG ka alag caretaker hai. "
    "Koi electricity reading bhej raha hai, koi rent payment ka screenshot, aur kahin complaint pending hai. "
    "Lekin owner ko sabka status ek saath kahan dikhe? "
    "Isliye har PG business ke liye apna branded management app. "
    "Caretaker daily operations sambhalega. "
    "Tenant apna rent aur electricity bill dekhega. "
    "Aur aap ek dashboard se apne saare PG monitor karenge. "
    "Rent pending hai? Complaint unresolved hai? Ya electricity bill publish hona baaki hai? "
    "Sabka status ek jagah. "
    "Apne PG ke naam aur branding ke saath management app dekhna chahte hain? "
    "DM karein DEMO."
)

VOICE = "hi-IN-MadhurNeural" # High quality natural Hindi male voice
OUTPUT_FILE = r"d:\pg\audio\reel1_voiceover.mp3"

async def main():
    os.makedirs(r"d:\pg\audio", exist_ok=True)
    communicate = edge_tts.Communicate(SCRIPT_TEXT, VOICE, rate="+3%", pitch="+0Hz")
    print(f"Generating voiceover with {VOICE}...")
    await communicate.save(OUTPUT_FILE)
    print(f"Saved voiceover to {OUTPUT_FILE}")

if __name__ == "__main__":
    asyncio.run(main())
