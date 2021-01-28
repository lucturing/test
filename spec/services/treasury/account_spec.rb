require 'rails_helper'

RSpec.describe Treasury::Account do
  let(:account) { create(:account) }
  let(:subject) { described_class.new(account: account) }

  describe '#initialize' do
    it 'optionally takes an account' do
      expect { described_class.new }.to_not raise_error
      expect { subject }.to_not raise_error
    end
  end

  describe '#retrieve' do
    it 'should ask the client for API data and return that data' do
      expect(account.tp_id).to_not eq nil
      expect(subject.client).to receive(:get).with(
        resource: "#{Treasury::Account::RESOURCE}/#{account.tp_id}"
      ).and_return Treasury::Response.new(
                                                                                                  OpenStruct
                                                                                                    .new(
                                                                                                    status:
                                                                                                      200,
                                                                                                    body: {
                                                                                                      foo:
                                                                                                        'bar'
                                                                                                    }.to_json
                                                                                                  )
                                                                                                )
      expect(subject.retrieve).to eq OpenStruct.new(foo: 'bar')
    end

    it 'should ask the client for API data and be unsuccessful' do
      expect(Treasury::UptimeDetector).to receive(:online?).and_return true
      expect(account.tp_id).to_not eq nil
      account.update(updated_at: 7.hours.ago)
      expect(subject.client).to receive(:get).with(
        resource: "#{Treasury::Account::RESOURCE}/#{account.tp_id}"
      ).exactly(2).times.and_return Treasury::Response.new(
                                                                                                                   OpenStruct
                                                                                                                     .new(
                                                                                                                     status:
                                                                                                                       443,
                                                                                                                     body: {
                                                                                                                       foo:
                                                                                                                         'bar'
                                                                                                                     }.to_json
                                                                                                                   )
                                                                                                                 )
      expect(Raven).to receive(:capture_message).with(
        "Account #{account.tp_id} could not be retrieved from TP",
        extra: { account_id: account.id }
      )
      expect(subject.retrieve).to eq OpenStruct.new
    end
  end

  describe '#params_from_data' do
    let(:data) do
      {
        id: '1234',
        account_number: '999999',
        available_balance: '1000',
        name: 'John',
        funded: true,
        locked: false,
        account_type: 'savings',
        status: 'open'
      }
    end
    it 'raises an argument error if nothing is passed' do
      expect { subject.params_from_data }.to raise_error ArgumentError
      expect { subject.params_from_data({}) }.to_not raise_error
    end

    it 'returns the expected object with null values if data is empty' do
      expect(subject.params_from_data({})).to eq(
        {
          tp_id: nil,
          mask: '',
          last_available_balance: 0,
          name: nil,
          tp_funded: nil,
          tp_locked: nil,
          tp_type: nil,
          status: nil
        }
      )
    end

    it 'returns the expected object when data is correct and funded' do
      Timecop.freeze do
        expect(subject.params_from_data(data)).to eq(
          {
            tp_id: '1234',
            mask: '9999',
            last_available_balance: '1000',
            name: 'John',
            tp_funded: true,
            tp_locked: false,
            tp_type: 'savings',
            status: 'open',
            initially_funded_at: Time.now.utc
          }
        )
      end
    end

    it 'returns the expected object when data is correct and is not funded' do
      Timecop.freeze do
        expect(subject.params_from_data(data.merge(funded: false))).to eq(
          {
            tp_id: '1234',
            mask: '9999',
            last_available_balance: '1000',
            name: 'John',
            tp_funded: false,
            tp_locked: false,
            tp_type: 'savings',
            status: 'open'
          }
        )
      end
    end

    it 'returns the expected object when data is correct and account is already funded' do
      account.update(initially_funded_at: Time.now.utc)
      expect(subject.params_from_data(data)).to eq(
        {
          tp_id: '1234',
          mask: '9999',
          last_available_balance: '1000',
          name: 'John',
          tp_funded: true,
          tp_locked: false,
          tp_type: 'savings',
          status: 'open'
        }
      )
    end
  end

  describe '#create_from_id' do
    let(:account_app) { create(:account_application) }
    let(:tp_id) { 'tp_1' }
    let!(:subject) { described_class.new }
    let(:action) do
      subject.create_from_id(id: tp_id, account_application: account_app)
    end

    let(:tp_data) do
      {
        tp_id: tp_id,
        mask: '9999',
        last_available_balance: 1000,
        name: 'John',
        tp_funded: true,
        tp_locked: false,
        tp_type: 'savings',
        status: 'open',
        initially_funded_at: Time.now.utc
      }
    end
    it 'requires an id and account application' do
      expect { subject.create_from_id }.to raise_error ArgumentError
      expect { subject.create_from_id(id: tp_id) }.to raise_error ArgumentError

      allow_any_instance_of(Treasury::Account).to receive(
        :retrieve
      ).and_return Treasury::Response.new(
                                      OpenStruct.new(
                                        status: 200, body: {}.to_json
                                      )
                                    )
      allow(subject).to receive(:params_from_data).and_return tp_data
      # expect { action }.to_not raise_error
    end

    it 'retrieves account data from Treasury Prime' do
      Timecop.freeze do
        standin = Treasury::Account.new(account: OpenStruct.new(tp_id: tp_id))
        expect(standin).to receive(:retrieve).and_return Treasury::Response.new(
                                        OpenStruct.new(
                                          status: 200,
                                          body: {
                                            id: tp_id,
                                            mask: tp_data[:mask],
                                            available_balance:
                                              tp_data[:last_available_balance],
                                            name: tp_data[:name],
                                            account_type: tp_data[:tp_type],
                                            status: tp_data[:status]
                                          }.to_json
                                        )
                                      ).data
        expect(Treasury::Account).to receive(:new).with(
          account: OpenStruct.new(tp_id: tp_id, updated_at: Time.now.utc)
        ).and_return standin
        action
      end
    end

    context 'with a mocked TP retrieve' do
      before do
        allow_any_instance_of(Treasury::Account).to receive(
          :retrieve
        ).and_return Treasury::Response.new(
                                        OpenStruct.new(
                                          status: 200,
                                          body: {
                                            id: tp_id,
                                            account_number: tp_data[:mask],
                                            available_balance:
                                              tp_data[:last_available_balance],
                                            name: tp_data[:name],
                                            account_type: tp_data[:tp_type],
                                            status: tp_data[:status]
                                          }.to_json
                                        )
                                      ).data
      end

      it 'creates an account with expected attributes' do
        expect(subject.account).to eq nil
        expect { action }.to change(Account, :count).by 1
        expect(subject.account.tp_id).to eq tp_id
        expect(subject.account.mask).to eq tp_data[:mask].to_i
        expect(subject.account.last_available_balance).to eq tp_data[
             :last_available_balance
           ]
        expect(subject.account.name).to eq tp_data[:name]
        expect(subject.account.tp_type).to eq tp_data[:tp_type]
        expect(subject.account.status).to eq tp_data[:status]
      end

      it 'creates the correct account user associations' do
        action
        expect(subject.account.user_ids).to eq account_app.user_ids.map(&:to_i)
      end

      it 'updates account application status' do
        expect(account_app.status).to_not eq 'approved'
        action
        expect(account_app.reload.status).to eq 'approved'
      end

      it 'registers the account with HT' do
        standin = HiddenTemple::Account.new(account: Account.new)
        expect(standin).to receive(:upsert)
        expect(HiddenTemple::Account).to receive(:new).and_return standin
        action
      end

      it 'returns an account' do
        expect(action).to be_a Account
      end
    end
  end
end
