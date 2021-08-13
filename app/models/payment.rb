class Payment
  include ActiveModel::Model
  attr_accessor :payment

  delegate :amount_in_cents, :id, to: :payment

  def to_h
    {
      amount_in_cents: amount_in_cents,
      to_name: to_name,
      from_name: from_name,
      type: type,
      memo: memo,
      send_date: send_date,
      est_arrival_date: estimated_arrival_dates.to_h
    }
  end

  def to_name
    to.name
  end

  def from_name
    payment.from.nickname
  end

  def type
    if is_bill_payment?
      'Check'
    else
      payment.wire? ? 'Wire' : 'ACH'
    end
  end

  def memo
    payment.try(:memo) || payment.try(:notes)
  end

  def send_date
    payment.try(:send_date) || payment.try(:process_on)
  end

  def estimated_arrival_dates
    OpenStruct.new(from: estimator.from, to: estimator.to)
  end

  private

  def to
    @to ||= is_bill_payment? ? payment.bill_counterparty : payment.to
  end

  def is_bill_payment?
    @is_bill_payment ||= payment.is_a?(BillPayment)
  end

  def estimator
    @estimator ||=
      Payments::CompletionEstimator.new(
        send_on: send_date,
        payment_method: payment_method,
        service: is_bill_payment? ? nil : payment.service
      )
  end

  def payment_method
    if is_bill_payment?
      payment.bill_counterparty.payment_method
    else
      ::Transfers::ProviderDeriver.which_for(payment)
    end
  end
end
