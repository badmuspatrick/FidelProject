"""
WebSocket URL Configuration for Video Analysis
"""
from django.urls import re_path
from . import consumers

websocket_urlpatterns = [
    # Video analysis WebSocket endpoint - multiple patterns for flexibility
    re_path(r'ws/video-analysis/?$', consumers.VideoAnalysisConsumer.as_asgi()),
    re_path(r'ws/video/?$', consumers.VideoAnalysisConsumer.as_asgi()),
    # Pattern without trailing slash
    re_path(r'ws/video-analysis$', consumers.VideoAnalysisConsumer.as_asgi()),
]
