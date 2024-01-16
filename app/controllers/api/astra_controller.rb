class Api::AstraController < Api::BaseController
  def balance
    account = AccountOwnership.find_by(astra_id: params[:resource_id])&.account

    return render status: 404, text: 'Account not found' unless account

    render status: 200,
           json: {
             available_balance: account.last_available_balance,
             current_balance: account.last_current_balance
           }
  end
end
