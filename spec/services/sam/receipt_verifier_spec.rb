require 'rails_helper'

RSpec.describe Sam::ReceiptVerifier do
  let!(:user) { create :user }
  let(:convo) { create :conversation, :unanswered_cx, users: [user] }
  let!(:comment) do
    create :comment,
           flagged_for_sam: true,
           sam_processed_at: 15.minutes.ago,
           creator: user,
           conversation: convo
  end
  subject { described_class.new(comment: comment) }

  describe '#process' do
    context 'comment is not flagged for Sam' do
      let(:comment) { create :comment, creator: user, conversation: convo }

      it 'returns false' do
        expect(subject.process).to eq false
      end
    end

    context 'no response from Sam' do
      it 'returns false' do
        expect(subject.process).to eq false
      end

      it 'sends an autoresponder' do
        expect_any_instance_of(Conversations::Autoresponder).to receive(
          :respond_with_default
        )
        subject.process
      end

      it 'sets receipt_verification_run_at' do
        expect { subject.process }.to change {
            comment.reload.receipt_verification_run_at
          }
          .from(nil)
          .to(Time)
      end

      it 'does not set sam_responded' do
        expect { subject.process }.to_not(
          change { comment.reload.sam_responded }.from(false)
        )
      end
    end

    context 'response from Sam' do
      let!(:sam_comment) do
        create :comment,
               creator: Admin.system_account,
               comment_type: 'sam',
               conversation: convo
      end

      it 'returns true' do
        expect(subject.process).to eq true
      end

      it 'sets receipt_verification_run_at' do
        expect { subject.process }.to change {
            comment.reload.receipt_verification_run_at
          }
          .from(nil)
          .to(Time)
      end

      it 'sets sam_responded' do
        expect { subject.process }.to change { comment.reload.sam_responded }
          .from(false)
          .to(true)
      end
    end

    context 'older response from Sam' do
      let!(:sam_comment) do
        create :comment,
               creator: Admin.system_account,
               comment_type: 'sam',
               conversation: convo,
               created_at: 20.minutes.ago
      end

      it 'returns false' do
        expect(subject.process).to eq false
      end

      it 'sends an autoresponder' do
        expect_any_instance_of(Conversations::Autoresponder).to receive(
          :respond_with_default
        )
        subject.process
      end

      it 'sets receipt_verification_run_at' do
        expect { subject.process }.to change {
            comment.reload.receipt_verification_run_at
          }
          .from(nil)
          .to(Time)
      end
    end
  end
end
