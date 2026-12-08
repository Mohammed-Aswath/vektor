"""Exponential backoff retry decorator using tenacity."""

from tenacity import (
    retry,
    stop_after_attempt,
    wait_exponential,
    retry_if_exception_type,
    before_sleep_log,
)
import logging
from pipeline.utils.logger import logger


def create_retry_decorator(
    max_attempts: int = 3,
    min_wait: float = 2.0,
    max_wait: float = 10.0,
    exception_types: tuple = (Exception,),
):
    """Creates a retry decorator with exponential backoff and logging."""
    return retry(
        stop=stop_after_attempt(max_attempts),
        wait=wait_exponential(multiplier=2, min=min_wait, max=max_wait),
        retry=retry_if_exception_type(exception_types),
        before_sleep=before_sleep_log(logger, logging.WARNING),
        reraise=True,
    )


# Standard default retry decorator (3 attempts, 2s base)
standard_retry = create_retry_decorator()
