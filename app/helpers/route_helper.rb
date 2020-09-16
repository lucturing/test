module RouteHelper
  def messages_url
    return 'https://card-preprod.askzeta.com/chat'
    to_url 'chat'
  end

  def password_reset_url(token)
    to_url "reset-password?token=#{token}"
  end

  def invitation_claim_url(token)
    to_url "partner-welcome?claim_token=#{token}"
  end

  def new_invitation_url
    to_url 'invitations/new'
  end

  def link_connect_url
    to_url 'accounts/add'
  end

  def user_verify_url(token:)
    to_url "user/verify?token=#{token}"
  end

  def edit_user_password_url(user, reset_password_token:)
    to_url "user/reset-password/#{user.id}?reset_password_token=#{
             reset_password_token
           }"
  end

  def user_unlock_url(unlock_token:)
    to_url 'user/reset-password'
  end

  def overview_url
    to_url 'overview'
  end

  def budget_url
    to_url 'budget-summary'
  end

  def accounts_url
    to_url 'accounts'
  end

  def spending_url
    to_url 'spending'
  end

  def edit_budget_url
    to_url 'budgets'
  end

  def goal_url
    to_url 'goals'
  end

  def bill_url
    to_url 'bills'
  end

  def tasks_url
    to_url 'tasks'
  end

  def tips_url
    to_url 'settings/tips'
  end

  def digest_customize_url
    to_url 'settings/digest'
  end

  def transactions_url
    to_url 'transactions'
  end

  def edit_profile_url(user)
    to_url "profiles/#{user.id}"
  end

  def vendor_review_url(vendor)
    to_url "admin/vendors/#{vendor.id}"
  end

  def welcome_url
    to_url 'welcome'
  end

  def affiliate_record_path(affiliate)
    to_url "a/#{affiliate.referral_links.first&.slug}"
  end

  def refer_a_friend_record_url(referral_link)
    to_url "refer-a-friend/#{referral_link&.slug}"
  end

  def referrals_dashboard_url
    to_url 'profile/referrals'
  end

  def shortlink_url(slug:)
    Rails.application.routes.url_helpers.shortlink_url(slug: slug)
  end

  def to_url(path)
    Rails.application.routes.url_helpers.root_url + path
  end
end
