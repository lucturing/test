module RouteHelper
  def messages_url
    to_url 'messages'
  end

  def statements_url
    to_url 'statements'
  end

  def password_reset_url(token)
    to_url "reset-password?token=#{token}"
  end

  def invitation_claim_url(token)
    to_url "auth/invited/welcome/confirm-invite?claimToken=#{token}"
  end

  def overview_url
    to_url 'overview'
  end

  def check_deposit_url(obj)
    to_url "check_deposits/details?id=#{obj.id}"
  end

  def to_url(path)
    ENV.fetch('EMAIL_HOST_URL', 'http://localhost:3000') + '/' + path
  end
end
