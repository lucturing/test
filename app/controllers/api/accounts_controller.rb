class Api::AccountsController < Api::BaseController
  def index
    account_data =
      current_user.accounts.map { |account| present_account(account) }
    render status: 200, json: { accounts: account_data }
  end

  def show
    unless params[:id]
      return render status: 404, json: { error: 'id must be present and valid' }
    end

    account = current_user.accounts.find_by(id: params[:id])
    unless account
      return render status: 404, json: { error: 'id must be present and valid' }
    end
    render status: 200, json: present_account(account)
  end

  private

  def present_account(account)
    {
      id: account.id,
      available_balance_in_cents: account.last_available_balance,
      current_balance_in_cents: account.last_current_balance,
      mask: account.mask,
      name: account.joint? ? 'Zeta Joint Account' : 'Zeta Personal Account'
    }
  end
end
