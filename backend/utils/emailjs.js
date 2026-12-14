const EMAILJS_URL = 'https://api.emailjs.com/api/v1.0/email/send';

function deliveryError(message) {
  const error = new Error(message);
  error.code = 'OTP_DELIVERY_UNAVAILABLE';
  return error;
}

/**
 * Sends an email using EmailJS REST API.
 * @param {string} toEmail - The recipient's email address.
 * @param {string} otpCode - The 6-digit OTP code.
 * @returns {Promise<boolean>} True if successful, throws error if not.
 */
const sendOtpEmail = async (toEmail, otpCode) => {
  const serviceId = process.env.EMAILJS_SERVICE_ID;
  const templateId = process.env.EMAILJS_TEMPLATE_ID;
  const publicKey = process.env.EMAILJS_PUBLIC_KEY;
  const privateKey = process.env.EMAILJS_PRIVATE_KEY;

  if (!serviceId || !templateId || !publicKey || !privateKey) {
    throw deliveryError('EmailJS configuration incomplete.');
  }

  const payload = {
    service_id: serviceId,
    template_id: templateId,
    user_id: publicKey,
    accessToken: privateKey,
    template_params: {
      to_email: toEmail,
      otp_code: otpCode
    }
  };

  try {
    const response = await fetch(EMAILJS_URL, {
      method: 'POST',
      signal: AbortSignal.timeout(12000),
      headers: {
        'Content-Type': 'application/json',
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Origin': 'http://localhost:3000',
        'Referer': 'http://localhost:3000/'
      },
      body: JSON.stringify(payload)
    });

    if (!response.ok) {
      // Do not log raw provider responses, which can contain private data.
      const reason = await response.text();
      if (/invalid[ _]grant|reconnect your gmail/i.test(reason)) {
        throw deliveryError('Reconnect the Gmail sender in EmailJS.');
      }
      throw deliveryError(`EmailJS rejected delivery (HTTP ${response.status}).`);
    }

    return true;
  } catch (error) {
    if (error.code === 'OTP_DELIVERY_UNAVAILABLE') throw error;
    throw deliveryError(error.name === 'TimeoutError'
      ? 'EmailJS request timed out.' : 'EmailJS request failed.');
  }
};

module.exports = {
  sendOtpEmail
};
