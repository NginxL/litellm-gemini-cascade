"""Minimal OpenAI-compatible client for the local cascade proxy."""

from openai import OpenAI

client = OpenAI(
    base_url="http://127.0.0.1:4000/v1",
    api_key="sk-local-litellm",
)

response = client.chat.completions.create(
    model="gemini-free-cascade",
    messages=[
        {
            "role": "user",
            "content": "Write a quick Rust function to reverse a string.",
        }
    ],
)

print(response.choices[0].message.content)
