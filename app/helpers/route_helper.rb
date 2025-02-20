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

  def additional_owner_claim_url(token)
    to_website_url "additional-invite?token=#{token}"
  end

  def overview_url
    to_url 'overview'
  end

  def move_money_url
    to_url 'movemoney'
  end

  def manage_account_url(account_id)
    to_url "manage_account?id=#{account_id}"
  end

  def check_deposit_returned_url(obj)
    to_url "check_deposits/returned?id=#{obj.id}"
  end

  def check_deposit_url(obj)
    to_url "check_deposits/submitted?id=#{obj.id}"
  end

  def check_deposit_errored_url(obj)
    to_url "check_deposits/errored?id=#{obj.id}"
  end

  def transfer_returned_url(obj)
    to_url "transfers?id=#{obj.id}"
  end

  def transfer_errored_url(obj)
    to_url "transfers?id=#{obj.id}"
  end

  def transfers_url
    to_url 'transfers'
  end

  def transactions_url
    to_url 'transactions'
  end

  def transaction_url(obj)
    to_url "#transactions/show?id=#{obj.id}"
  end

  def zetaplus_url
    to_url 'zetaplus'
  end

  def show_transfer_url(obj)
    to_url "transfers?id=#{obj.id}"
  end

  def update_address_url
    to_url 'update_address'
  end

  def show_automation_instance_url(obj)
    to_url "payday?id=#{obj.id}"
  end

  def edit_automation_url(obj)
    to_url "automations/edit?id=#{obj.id}"
  end

  def show_zetapay_tx_url(obj)
    to_url "zetapay?id=#{obj.id}"
  end

  def cards_url(obj = nil)
    if obj
      to_url "cards?id=#{obj.id}"
    else
      to_url 'cards'
    end
  end

  def to_url(path)
    ENV.fetch('EMAIL_HOST_URL', 'http://localhost:3000') + '/' + path
  end

  def to_next_url(path)
    ENV.fetch('NEXT_HOST_URL', 'https://next-preprod.askzeta.com') + '/' + path
  end

  def to_website_url(path)
    ENV.fetch('WEBSITE_URL', 'https://askzeta.com') + '/' + path
  end

  def april_filing_url(user:)
    ENV.fetch('NEXT_SSO_URL', 'https://next-preprod.askzeta.com') +
      "/april?ssoT=#{user.april_auth_token}"
  end
end
