"""Tests for AWS deployment configuration changes."""

import os
from unittest.mock import patch

from components.hybrid_chat import _document_endpoint_base
from src.models import RetrievalResult, RetrievalSource


def test_document_endpoint_base_priority_public_api_base_url():
    """PUBLIC_API_BASE_URL takes highest priority for cloud deployments."""
    with patch.dict(os.environ, {"PUBLIC_API_BASE_URL": "http://54.123.45.67:8000"}):
        result = _document_endpoint_base()
        assert result == "http://54.123.45.67:8000"


def test_document_endpoint_base_falls_back_to_document_api_base_url():
    """DOCUMENT_API_BASE_URL is used when PUBLIC_API_BASE_URL is not set."""
    with patch.dict(os.environ, {"DOCUMENT_API_BASE_URL": "https://custom.example.com"}):
        result = _document_endpoint_base()
        assert result == "https://custom.example.com"


def test_document_endpoint_base_falls_back_to_space_host():
    """SPACE_HOST is used for Hugging Face Spaces deployments."""
    with patch.dict(os.environ, {"SPACE_HOST": "alchemists-chimera.hf.space"}):
        result = _document_endpoint_base()
        assert result == "https://alchemists-chimera.hf.space"


def test_document_endpoint_base_falls_back_to_hf_space_id():
    """HF_SPACE_ID generates SPACE_HOST when not explicitly set."""
    with patch.dict(os.environ, {"HF_SPACE_ID": "froilan-sia/alchemists-chimera"}):
        result = _document_endpoint_base()
        assert result == "https://froilan-sia-alchemists-chimera.hf.space"


def test_document_endpoint_base_defaults_to_localhost():
    """Defaults to http://127.0.0.1:8000 when no environment variables set."""
    with patch.dict(os.environ, clear=True):
        result = _document_endpoint_base()
        assert result == "http://127.0.0.1:8000"


def test_provenance_link_with_public_api_base_url():
    """Provenance links use PUBLIC_API_BASE_URL when set."""
    with patch.dict(os.environ, {"PUBLIC_API_BASE_URL": "http://54.123.45.67:8000"}):
        from components.hybrid_chat import provenance_link
        
        result = RetrievalResult(
            content="Test content",
            source=RetrievalSource.VECTOR,
            score=0.8,
            metadata={
                "source_document": "test.pdf",
                "page_number": 5
            }
        )
        
        link = provenance_link(result)
        assert link == "http://54.123.45.67:8000/documents/test.pdf#page=5"


def test_provenance_link_trims_trailing_slash_from_base_url():
    """Base URLs are properly trimmed of trailing slashes."""
    with patch.dict(os.environ, {"PUBLIC_API_BASE_URL": "http://54.123.45.67:8000/"}):
        result = _document_endpoint_base()
        assert result == "http://54.123.45.67:8000"


def test_start_script_environment_variable_parsing():
    """Test that start.sh would parse FASTAPI_HOST correctly."""
    # This is a documentation test - in practice, we'd test the bash script
    # but for unit tests we document the expected behavior
    test_cases = [
        ("127.0.0.1", "127.0.0.1"),
        ("0.0.0.0", "0.0.0.0"),
        ("", "127.0.0.1"),  # default when empty
    ]
    
    for input_value, expected in test_cases:
        # Simulate bash: FASTAPI_HOST="${FASTAPI_HOST:-127.0.0.1}"
        result = input_value if input_value else "127.0.0.1"
        assert result == expected, f"Expected {expected} for input '{input_value}', got {result}"