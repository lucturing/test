require 'rails_helper'

RSpec.describe Accounts::Holds do
  let!(:account) { create(:account, :miser) }

  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'expects an account' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#refresh' do
    let!(:pending) do
      create(
        :tran,
        account: account,
        pending: true,
        code: 'miser_merchant_hold'
      )
    end
    let!(:posted) { create(:tran, account: account, pending: false) }

    it 'deletes existing pendings' do
      expect(account.vault_client).to receive_message_chain(
        :merchant_hold_api,
        :get
      ).and_return OpenStruct.new(data: OpenStruct.new(error: nil, holds: []))
      expect(account.trans.pending.count).to eq 1
      subject.refresh
      expect(account.reload.trans.pending.count).to eq 0
    end

    it 'doesnt error if there is a TP error' do
      expect(account.vault_client).to receive_message_chain(
        :merchant_hold_api,
        :get
      ).and_return OpenStruct.new(
                                                                  data:
                                                                    OpenStruct
                                                                      .new(
                                                                      error:
                                                                        'Active hold data for account is currently unavailable'
                                                                    )
                                                                )

      # changes by 1 bc the pending gets deleted
      expect { subject.refresh }.to change(account.trans, :count).by(-1)
    end

    it 'creates new pending trans that are present in holds' do
      holds = [
        {
          'amount' => '20.95',
          'created_at' => '2020-10-21T18:53:00Z',
          'expires_at' => '2020-10-26T00:00:00Z',
          'desc' => 'PEETSCOFFEE/MIGHTYLE EMERYVILLE CA US'
        },
        {
          'amount' => '31.52',
          'created_at' => '2020-10-22T18:53:00Z',
          'expires_at' => '2020-10-27T00:00:00Z',
          'desc' => 'Etsy.com - HeyMountain Brooklyn NY US'
        },
        {
          'amount' => '34.57',
          'created_at' => '2020-10-23T18:53:00Z',
          'expires_at' => '2020-10-28T00:00:00Z',
          'desc' => 'POWELLS.COM PORTLAND OR US'
        }
      ]
      expect(account.vault_client).to receive_message_chain(
        :merchant_hold_api,
        :get
      ).and_return OpenStruct.new(
                                                                  data:
                                                                    OpenStruct
                                                                      .new(
                                                                      id:
                                                                        account
                                                                          .tp_id,
                                                                      total_hold_amount:
                                                                        '87.04',
                                                                      holds:
                                                                        holds
                                                                    )
                                                                )
      subject.refresh
      account.reload
      expect(account.trans.pending.count).to eq 3
      holds.map do |hold_data|
        amt_in_cents = (BigDecimal(hold_data['amount']) * 100).to_i * -1
        tran = account.trans.pending.find_by(amount_in_cents: amt_in_cents)
        expect(tran.occurred_at).to eq DateTime.parse(hold_data['created_at'])
        expect(tran.merchant_hold_expires_at).to eq DateTime.parse(
             hold_data['expires_at']
           )
        expect(tran.description).to eq hold_data['desc']
        expect(tran.name).to eq hold_data['desc']
        expect(tran.type_source).to eq 'card'
      end
    end

    it 'safely handles duplicates' do
      holds = [
        {
          'amount' => '20.95',
          'created_at' => '2020-10-21T18:53:00Z',
          'expires_at' => '2020-10-26T00:00:00Z',
          'desc' => 'PEETSCOFFEE/MIGHTYLE EMERYVILLE CA US'
        },
        {
          'amount' => '20.95',
          'created_at' => '2020-10-21T18:53:00Z',
          'expires_at' => '2020-10-26T00:00:00Z',
          'desc' => 'PEETSCOFFEE/MIGHTYLE EMERYVILLE CA US'
        }
      ]
      expect(account.vault_client).to receive_message_chain(
        :merchant_hold_api,
        :get
      ).and_return OpenStruct.new(
                                                                  data:
                                                                    OpenStruct
                                                                      .new(
                                                                      id:
                                                                        account
                                                                          .tp_id,
                                                                      total_hold_amount:
                                                                        '20.95',
                                                                      holds:
                                                                        holds
                                                                    )
                                                                )
      expect { subject.refresh }.to_not raise_error
      account.reload
      expect(account.trans.pending.count).to eq 1
    end
  end

  describe '#float_str_to_cents_int' do
    it 'properly converts 20.95' do
      expect(subject.float_str_to_cents_int('20.95')).to eq 2095
    end

    it 'properly converts 34.57' do
      expect(subject.float_str_to_cents_int('34.57')).to eq 3457
    end
  end
end
