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
      return render status: 404, text: 'Object not found'
    end
    transfer = Transfer.find_by(id: params[:id].gsub('zeta_', ''))
    return render status: 404, text: 'Object not found' unless transfer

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
end
