from google import genai

client = genai.Client()

response = client.models.generate_content(
    model="gemini-3.5-flash-lite",
    contents="Halo Gemini, tes dari gemini.py!",
)

print(response.text)
