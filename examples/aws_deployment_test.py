#!/usr/bin/env python3
"""Example demonstrating AWS deployment configuration changes."""

import os
from unittest.mock import patch

from components.hybrid_chat import _document_endpoint_base, provenance_link
from src.models import RetrievalResult, RetrievalSource


def demonstrate_provenance_link_configuration():
    """Show how provenance links change with different environment configurations."""
    
    # Test result with document metadata
    test_result = RetrievalResult(
        content="HKMA requires an 8% capital ratio for banks.",
        source=RetrievalSource.VECTOR,
        score=0.85,
        metadata={
            "source_document": "HKMA_Circular_2026.pdf",
            "page_number": 42,
            "chunk_id": "chunk-123"
        }
    )
    
    print("Provenance Link Configuration Examples:")
    print("=" * 50)
    
    # 1. Local development (default)
    with patch.dict(os.environ, clear=True):
        link = provenance_link(test_result)
        print(f"1. Local development (default):")
        print(f"   Environment: No special variables")
        print(f"   Result: {link}")
        print()
    
    # 2. Hugging Face Spaces deployment
    with patch.dict(os.environ, {"SPACE_HOST": "alchemists-chimera.hf.space"}):
        link = provenance_link(test_result)
        print(f"2. Hugging Face Spaces:")
        print(f"   Environment: SPACE_HOST=alchemists-chimera.hf.space")
        print(f"   Result: {link}")
        print()
    
    # 3. AWS EC2 deployment with public IP
    with patch.dict(os.environ, {"PUBLIC_API_BASE_URL": "http://54.123.45.67:8000"}):
        link = provenance_link(test_result)
        print(f"3. AWS EC2 deployment:")
        print(f"   Environment: PUBLIC_API_BASE_URL=http://54.123.45.67:8000")
        print(f"   Result: {link}")
        print()
    
    # 4. Custom reverse proxy deployment
    with patch.dict(os.environ, {"DOCUMENT_API_BASE_URL": "https://chimera.example.com/api"}):
        link = provenance_link(test_result)
        print(f"4. Custom reverse proxy:")
        print(f"   Environment: DOCUMENT_API_BASE_URL=https://chimera.example.com/api")
        print(f"   Result: {link}")
        print()


def demonstrate_start_script_configuration():
    """Show how start.sh handles different FastAPI host configurations."""
    
    print("FastAPI Host Configuration Examples:")
    print("=" * 50)
    
    configurations = [
        ("Local development (safe)", "127.0.0.1", "Only accessible from localhost"),
        ("Cloud deployment", "0.0.0.0", "Accessible from any network interface"),
        ("Custom host", "192.168.1.100", "Bind to specific interface"),
    ]
    
    for name, host, description in configurations:
        print(f"{name}:")
        print(f"  Command: FASTAPI_HOST={host} ./start.sh")
        print(f"  Description: {description}")
        print(f"  FastAPI will listen on: {host}:8000")
        print()


if __name__ == "__main__":
    print("Alchemist's Chimera - AWS Deployment Configuration Demo")
    print("=" * 60)
    print()
    
    demonstrate_provenance_link_configuration()
    demonstrate_start_script_configuration()
    
    print("\n" + "=" * 60)
    print("Summary:")
    print("- PUBLIC_API_BASE_URL is now the highest priority for cloud deployments")
    print("- FASTAPI_HOST can be set to 0.0.0.0 for EC2 public access")
    print("- Existing SPACE_HOST and DOCUMENT_API_BASE_URL continue to work")
    print("- Default fallback remains http://127.0.0.1:8000 for local development")