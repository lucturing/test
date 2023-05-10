require 'rails_helper'

RSpec.describe Paychecks::Destroyer do
  let(:account) { create(:account) }
  let(:stream) do
    create(
      :recurring_item_stream,
      source: account,
      flow: 'paycheck',
      archived_at: Time.current
    )
  end
  let(:paycheck) do
    create(:paycheck, recurring_item_stream: stream, account: account)
  end
  let(:user) { paycheck.creator }

  subject { described_class.new(paycheck: paycheck, editor: user) }

  describe 'process' do
    context 'for paycheck with no rules' do
      it 'archives it' do
        expect { subject.process }.to change(paycheck, :deleted_at)
        expect(subject.paycheck.deleter).to eq user
        expect(subject.paycheck.recurring_item_stream.archived?).to eq false
      end
    end

    context 'for a paycheck with rules' do
      let!(:rule) { create(:paycheck_rule, paycheck: paycheck) }

      it 'archives paycheck rules' do
        destroyer =
          PaycheckRules::Destroyer.new(paycheck_rule: rule, editor: user)
        expect(destroyer).to receive(:process).and_call_original
        expect(PaycheckRules::Destroyer).to receive(:new).with(
          paycheck_rule: rule,
          editor: user
        ).and_return destroyer
        subject.process
      end
    end
  end
end
