require 'rails_helper'

RSpec.describe Limits::Upserter do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:limit_restriction) do
    create(:limit_restriction, creator: user, limited_object: account)
  end

  let(:subject) do
    described_class.new(
      limit_type: 'ach_debit',
      limited_object: account,
      period: 'day',
      amount_in_cents: 50_000
    )
  end

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'persists a limit restriction' do
      expect { subject.process }.to change(LimitRestriction, :count).by(1)
      expect(subject.limit_restriction).to have_attributes(
        limited_object: account,
        amount_in_cents: 50_000,
        period: 'day',
        limit_type: 'ach_debit'
      )
    end
  end
end
