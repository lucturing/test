class Api::TransactionsController < Api::BaseController
  def index
    return render status: 404, json: { error: 'id must be present and valid' }

    account = current_user.accounts.find_by(id: params[:id])
    unless account
      return render status: 404, json: { error: 'id must be present and valid' }
    end

    from =
      if params[:from]
        begin
          Date.parse(params[:from])
        rescue ArgumentError
          return(
            render status: 404,
                   json: {
                     error:
                       'from date must be a valid date in format YYYY-MM-DD'
                   }
          )
        end
      else
        1.year.ago.to_date
      end

    to =
      if params[:to]
        begin
          Date.parse(params[:to])
        rescue ArgumentError
          return(
            render status: 404,
                   json: {
                     error: 'to date must be a valid date in format YYYY-MM-DD'
                   }
          )
        end
      else
        Date.today
      end

    render status: 200,
           json: {
             transactions:
               account.trans.where(occurred_at: from..to).map { |tx|
                 present_transaction(tx)
               }
           }
  end

  def present_transaction(tx)
    {
      id: tx.id,
      amount_in_cents: tx.amount_in_cents,
      name: tx.name,
      description: tx.description,
      occurred_at: tx.occurred_at,
      category: tx.category.name,
      pending: tx.pending
    }
  end
end
