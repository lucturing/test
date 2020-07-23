require 'rails_helper'

RSpec.describe Treasury::Counterparty do
  let(:user) { create(:user) }
  let(:cp) { create(:counterparty, creator: user) }

  before do
    AccessibleCounterparty.create(
      user: user, counterparty: cp, added_by_id: user.id
    )
  end

  let(:subject) { described_class.new }

  describe '#new' do
    it 'optionally takes ach data and a name on the account' do
      expect { described_class.new }.to_not raise_error
      expect { described_class.new(ach: { foo: 'bar' }) }.to_not raise_error
      expect {
        described_class.new(
          ach: { foo: 'bar', name_on_account: user.first_name }
        )
      }.to_not raise_error
    end
  end

  describe '#retrieve' do
    let(:id) { '1234' }

    it 'expects an id' do
      expect { subject.retrieve }.to raise_error ArgumentError
      allow(subject.client).to receive(:get).and_return OpenStruct.new(data: {})
      expect { subject.retrieve(id: id) }.to_not raise_error
    end

    it 'should ask the client for API data and return that data' do
      expected_resource = "#{Treasury::Counterparty::RESOURCE}/#{id}"
      expect(subject.client).to receive(:get).with(
        resource: expected_resource
      ).and_return OpenStruct.new(data: { foo: 'bar' })

      expect(subject.retrieve(id: id)).to eq({ foo: 'bar' })
    end
  end

  describe '#valid_for_create?' do
    let(:ach_data) do
      { account: '12345', routing: '01234', account_type: 'checking' }
    end

    let(:subject) do
      described_class.new(ach: ach_data, name_on_account: user.first_name)
    end

    it 'should return false if ach is nil' do
      expect(
        described_class.new(ach: nil, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end

    it 'should return false if ach is an empty hash object' do
      expect(
        described_class.new(ach: {}, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end

    it 'should return false if name_on_account isnt present' do
      expect(
        described_class.new(ach: ach_data, name_on_account: "")
          .valid_for_create?
      ).to eq false
    end

    it 'should return true if all the expected keys are present in ach' do
      expect(subject.valid_for_create?).to eq true
    end

    it 'should return false if the account key in ach is empty' do
      expect(
        described_class.new(ach: { account: '', routing: '01234', account_type: 'checking' }, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end

    it 'should return false if the account key in ach is null' do
      expect(
        described_class.new(ach: { account: nil, routing: '01234', account_type: 'checking' }, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end

    it 'should return false if ach has an empty routing key' do
      expect(
        described_class.new(ach: { account: '12345', routing: '', account_type: 'checking' }, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end

    it 'should return false if ach has a null routing key' do
      expect(
        described_class.new(ach: { account: '12345', routing: nil, account_type: 'checking' }, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end

    it 'should return false if ach has an empty account_type key' do
      expect(
        described_class.new(ach: { account: '12345', routing: '01234', account_type: '' }, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end

    it 'should return false if ach has a null account_type key' do
      expect(
        described_class.new(ach: { account: '12345', routing: '01234', account_type: nil }, name_on_account: user.first_name)
          .valid_for_create?
      ).to eq false
    end
  end

  describe '#create' do
    let(:ach) do
      OpenStruct.new(
        account: '12345', routing: '01234', account_type: 'checking'
      )
    end

    let(:subject) do
      described_class.new(ach: ach, name_on_account: user.first_name)
    end

    it 'calls to the TP client and returns the expected response' do
      mock_response = OpenStruct.new(ok: true)
      expected_response = OpenStruct.new(data: { ok: true })
      expect(subject.client).to receive(:post).with(
        resource: Treasury::Counterparty::RESOURCE,
        data: {
          name_on_account: user.first_name,
          ach: {
            account_number: ach.account,
            routing_number: ach.routing,
            account_type: ach.account_type
          }
        }
      ).and_return expected_response
      expect(subject.create).to eq expected_response.data
    end
  end
end
