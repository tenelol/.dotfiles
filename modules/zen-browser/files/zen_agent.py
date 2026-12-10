"""Attach Selenium to the running Zen that `zen-agent start` opened."""

import os

from selenium import webdriver
from selenium.webdriver.firefox.service import Service


def connect() -> webdriver.Firefox:
    """Return a driver on a new tab, leaving the user's tabs alone.

    geckodriver attaches to the existing Marionette port instead of launching
    a browser, so the driver works in the everyday profile and its logins.
    """
    port = os.environ.get("ZEN_AGENT_PORT", "2828")
    service = Service(
        service_args=["--connect-existing", "--marionette-port", port]
    )
    driver = webdriver.Firefox(options=webdriver.FirefoxOptions(), service=service)
    driver.switch_to.new_window("tab")
    return driver
