from dataclasses import dataclass
from typing import List, Optional
import datetime

@dataclass
class Deal:
    id: str
    store_name: str
    product_name: str
    price: float
    unit: Optional[str]
    confidence_score: float
    source_image_url: str
    created_at: str = datetime.datetime.utcnow().isoformat()
