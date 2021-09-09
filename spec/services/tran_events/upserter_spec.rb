require 'rails_helper'

RSpec.describe TranEvents::Upserter do
  let(:account) { create(:account) }
  let(:data) do
    {
      ach_id: nil,
      amount: '-30.00',
      balance: '100.00',
      check_id: nil,
      check_number: nil,
      date: Date.today.strftime("%Y-%m-%d"),
      desc: 'funds on auth-hold',
      fingerprint: '2k7vxetham4i1v3ceb5vs6',
      id: 'abc12',
      summary: "Bob's Chicken Shack",
      type: 'hold',
      wire: nil,
      wire_id: nil,
      billpay_payment_id: nil,
      type_source: nil,
      extended_timestamp: Time.current,
      related_transfer_ids: [],
    }
  end

  let(:subject) { described_class.new(data: data, account: account) }