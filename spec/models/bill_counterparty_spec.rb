# == Schema Information
#
# Table name: bill_counterparties
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  deleted_at               :datetime
#  deleter_type             :string
#  email                    :string
#  merchant_code            :string
#  name                     :string
#  payment_method           :string           default("tracked"), not null
#  requested_payment_method :string
#  state                    :string
#  street_address_1         :string
#  street_address_2         :string
#  tp_registered_at         :datetime
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  creator_id               :integer          not null
#  deleter_id               :integer
#  external_account_id      :string
#  original_object_id       :integer
#  tp_id                    :string
#
# Indexes
#
#  index_bill_counterparties_on_account_id      (account_id)
#  index_bill_counterparties_on_deleted_at      (deleted_at)
#  index_bill_counterparties_on_payment_method  (payment_method)
#  index_bill_counterparties_on_tp_id           (tp_id)
#
require 'rails_helper'

RSpec.describe BillCounterparty, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bcp) { create(:bill_counterparty, creator: user, account: account) }

  describe '#normalize_email' do
    it 'is called on create' do
      bcp =
        build(
          :bill_counterparty,
          creator: user,
          email: 'EMAIL@email.com',
          account: account
        )
      bcp.save
      expect(bcp.email).to eq 'email@email.com'
    end

    it 'is called on normal updates' do
      bcp.update(email: 'EMAIL@email.com')
      expect(bcp.email).to eq 'email@email.com'
    end
  end

  describe '#update_bills_from_activation' do
    let(:bill) do
      create(
        :bill,
        creator: user,
        account: account,
        bill_counterparty: bcp,
        starts_on: Date.current
      )
    end
    let(:bp) { bill.bill_payments.last }

    it 'force updates the send date when called' do
      expected = 2.days.from_now
      bp.update(send_date: expected)
      bcp.update_bills_from_activation
      expect(bp.reload.send_date).to_not eq expected
    end
  end
end
