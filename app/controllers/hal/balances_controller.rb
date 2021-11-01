class Hal::BalancesController < Hal::BaseController
  include ApplicationHelper

  def current_balance
    unless params[:ivr_key_1].present? && params[:ivr_key_2].present?
      return(
        render status: 403,
               json: {
                 error: 'ivr_key_1 and ivr_key_2 must be present and valid'
               }
      )
    end
    user =
      User.find_by(ivr_key_1: params[:ivr_key_1], ivr_key_2: params[:ivr_key_2])
    unless user
      return(
        render status: 403,
               json: {
                 error: 'ivr_key_1 and ivr_key_2 must be present and valid'
               }
      )
    end
    account = user.accounts.where(bank_client: 'fbo')
    balances = Accounts::BalancePresenter.new(account: account).present
    render status: 200,
           json: {
             available_to_spend:
               cents_to_dollars_string(
                 balances.available_checking_balance.to_i
               ),
             available_balance:
               cents_to_dollars_string(balances.total_balance.to_i)
           }
  end
end
