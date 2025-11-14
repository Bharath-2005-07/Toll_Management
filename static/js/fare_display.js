/**
 * Live Fare Display for Toll Management System
 * Fetches and displays fare in real-time based on vehicle type, start booth, and destination plaza.
 * Usage: Include this script in index.html and ensure form has:
 *   - #type_id (vehicle type select)
 *   - #start_booth_id (start booth select)
 *   - #destination_plaza_id (destination plaza select)
 *   - #live_price_value (element to display price)
 *   - #live_price_message (element to display status message)
 */

document.addEventListener('DOMContentLoaded', function() {
  // Find required form elements
  const typeEl = document.getElementById('type_id');
  const boothEl = document.getElementById('start_booth_id');
  const destEl = document.getElementById('destination_plaza_id');
  const priceEl = document.getElementById('live_price_value');
  const msgEl = document.getElementById('live_price_message');

  // Exit if any required element is missing
  if (!typeEl || !boothEl || !destEl || !priceEl || !msgEl) {
    console.warn('[Fare Display] Required form elements not found. Script disabled.');
    return;
  }

  let debounceTimer = null;

  // Get current form values
  function getCurrentValues() {
    return {
      type_id: typeEl.value.trim(),
      start_booth_id: boothEl.value.trim(),
      destination_plaza_id: destEl.value.trim()
    };
  }

  // Check if all required values are present
  function isReady(values) {
    return values.type_id && values.start_booth_id && values.destination_plaza_id;
  }

  // Schedule fare lookup with debounce
  function scheduleFareLookup() {
    const values = getCurrentValues();
    
    if (!isReady(values)) {
      priceEl.textContent = '--';
      msgEl.textContent = 'Select vehicle type, start booth and destination plaza.';
      msgEl.className = 'form-text mt-1';
      return;
    }

    priceEl.textContent = '...';
    msgEl.textContent = 'Fetching fare...';
    msgEl.className = 'form-text mt-1';
    
    clearTimeout(debounceTimer);
    debounceTimer = setTimeout(() => fetchFare(values), 250);
  }

  // Fetch fare from backend
  async function fetchFare(values) {
    try {
      const response = await fetch('/fare_lookup', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(values)
      });

      const data = await response.json();

      if (data.found && data.amount !== undefined && data.amount !== null) {
        priceEl.textContent = '₹ ' + data.amount;
        msgEl.textContent = 'Fare rule matched.';
        msgEl.className = 'form-text mt-1 text-success';
      } else {
        priceEl.textContent = '--';
        msgEl.textContent = data.message || 'No fare rules found for this route';
        msgEl.className = 'form-text mt-1 text-danger';
      }
    } catch (error) {
      priceEl.textContent = '--';
      msgEl.textContent = 'Error retrieving fare.';
      msgEl.className = 'form-text mt-1 text-warning';
      console.error('[Fare Display] Lookup failed:', error);
    }
  }

  // Attach event listeners
  [typeEl, boothEl, destEl].forEach(element => {
    element.addEventListener('change', scheduleFareLookup);
    element.addEventListener('input', scheduleFareLookup);
  });

  // Initial check
  scheduleFareLookup();
});
