"""
OpenAI/Groq AI Service for Video Analysis
Handles real-time video frame analysis for drowsiness detection
"""
import os
import base64
import json
import asyncio
from typing import Optional
from PIL import Image
import io

OPENAI_AVAILABLE = False
GROQ_AVAILABLE = False

try:
    from openai import OpenAI
    OPENAI_AVAILABLE = True
except ImportError:
    pass

try:
    from groq import Groq
    GROQ_AVAILABLE = True
except ImportError:
    pass

from .groq_service import GroqVideoAnalysisService


class OpenAIVideoAnalysisService:
    """Service for analyzing video frames using OpenAI GPT-4o with vision"""
    
    def __init__(self, api_key: Optional[str] = None):
        if not OPENAI_AVAILABLE:
            raise ImportError("OpenAI package not installed")
        
        self.api_key = api_key or os.getenv('OPENAI_API_KEY')
        if not self.api_key:
            raise ValueError("OPENAI_API_KEY not found")
        
        self.client = OpenAI(api_key=self.api_key)
        self.model = "gpt-4o"
    
    def encode_image(self, image: Image.Image) -> str:
        buffer = io.BytesIO()
        image.save(buffer, format='JPEG', quality=85)
        return base64.b64encode(buffer.getvalue()).decode('utf-8')
    
    async def analyze_frame(self, frame_data: bytes) -> dict:
        try:
            image = Image.open(io.BytesIO(frame_data))
            base64_image = self.encode_image(image)
            
            messages = [
                {
                    "role": "system",
                    "content": "You are a driver drowsiness detection system."
                },
                {
                    "role": "user",
                    "content": [
                        {"type": "text", "text": "Analyze this driver monitoring frame for drowsiness. Respond with JSON: {drowsiness_level, confidence, observations, recommended_action}"},
                        {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + base64_image}}
                    ]
                }
            ]
            
            loop = asyncio.get_event_loop()
            response = await loop.run_in_executor(
                None,
                lambda: self.client.chat.completions.create(
                    model=self.model,
                    messages=messages,
                    max_tokens=500,
                    temperature=0.3
                )
            )
            
            content = response.choices[0].message.content.strip()
            
            try:
                result = json.loads(content)
            except json.JSONDecodeError:
                start = content.find('{')
                end = content.rfind('}') + 1
                if start != -1 and end != 0:
                    result = json.loads(content[start:end])
                else:
                    result = {
                        "drowsiness_level": "awake",
                        "confidence": 0.8,
                        "observations": ["Frame captured"],
                        "recommended_action": "Continue monitoring"
                    }
            
            return result
            
        except Exception as e:
            return {
                "error": str(e),
                "drowsiness_level": "unknown",
                "confidence": 0.0,
                "observations": ["Failed to analyze"],
                "recommended_action": "Check connection"
            }


class GroqVideoAnalysisServiceWrapper:
    def __init__(self):
        if not GROQ_AVAILABLE:
            raise ImportError("Groq not available")
        self._service = None
    
    def _get_service(self):
        if self._service is None:
            self._service = GroqVideoAnalysisService()
        return self._service
    
    async def analyze_frame(self, frame_data: bytes) -> dict:
        service = self._get_service()
        return await service.analyze_frame(frame_data)


_openai_service = None
_groq_wrapper = None


def get_openai_video_analysis_service():
    global _openai_service, _groq_wrapper
    
    openai_key = os.getenv('OPENAI_API_KEY')
    if openai_key:
        if _openai_service is None:
            _openai_service = OpenAIVideoAnalysisService(api_key=openai_key)
        return _openai_service
    
    groq_key = os.getenv('GROQ_API_KEY')
    if groq_key:
        if _groq_wrapper is None:
            _groq_wrapper = GroqVideoAnalysisServiceWrapper()
        return _groq_wrapper
    
    raise ValueError("Set OPENAI_API_KEY or GROQ_API_KEY")


async def process_frame_batch(frames: list) -> list:
    service = get_openai_video_analysis_service()
    tasks = [service.analyze_frame(frame) for frame in frames]
    return await asyncio.gather(*tasks)
