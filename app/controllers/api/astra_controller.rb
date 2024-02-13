class Api::AstraController < Api::BaseController
  skip_before_action :require_current_user

  def balance
    account = AccountOwnership.find_by(astra_id: params[:resource_id])&.account

    return render status: 404, text: 'Account not found' unless account

    render status: 200,
           json: {
             available_balance: account.last_available_balance,
             current_balance: account.last_current_balance
           }
  end

  def transfer
    unless params[:id] && params[:id].include?('zeta_')
      return render status: 404, json: { text: 'Object not found' }
    end
    transfer = Transfer.find_by(id: params[:id].gsub('zeta_', ''))
    unless transfer
      return render status: 404, json: { text: 'Object not found' }
    end

    render status: 200,
           json: {
             addenda: transfer.astra_addenda,
             trace_number: transfer.tp_id,
             amount: '%.2f' % (transfer.amount_in_cents.to_f / 100),
             status: transfer.status,
             type_of_payment: transfer.astra_transfer_type,
             destination: Astra::Utils.fbo_account_number.to_s
           }
  end

  def customer
    unless params[:id] && params[:id].include?('zeta_')
      return render status: 404, json: { text: 'Customer not found' }
    end

    # Astra sends us the user id with a 'zeta_' prefix (See `customer_id` in Tokenizer#token_params)
    user = User.find_by(id: params[:id].gsub('zeta_', ''))
    return render status: 404, json: { text: 'Customer not found' } unless user

    render status: 200,
           json: {
             customer_id: user.astra_id,
             first_name: user.first_name,
             last_name: user.last_name,
             phone: "+1#{user.phone_number}",
             lastAuthenticationTime: user.updated_at.iso8601
           }
  end
end
