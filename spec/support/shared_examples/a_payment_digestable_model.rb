RSpec.shared_examples 'a payment_digestable model' do |paysomeone_context:|
  it { should have_many(:payment_digest_objects) }
  it { should have_many(:payment_digests) }

  describe '#paysomeone?' do
    context 'paysomeone' do
      let(:record) do
        create(described_class.name.underscore, context: paysomeone_context)
      end

      it 'is true when the context is for paysomeone' do
        expect(record.paysomeone?).to be true
      end
    end

    context 'not paysomeone' do
      let(:record) { create(described_class.name.underscore) }

      it 'is false when the context is not for paysomeone' do
        expect(record.paysomeone?).to be false
      end
    end
  end

  describe '#add_to_payment_digest' do
    let(:account) { record.account }

    context 'object is for paysomeone' do
      let(:record) do
        create(described_class.name.underscore, context: paysomeone_context)
      end

      it 'adds the object to the correct digests' do
        expect { record.add_to_payment_digest }.to(
          change { record.reload.payment_digests.to_a }
            .from([])
            .to([a_kind_of(PaymentDigest), a_kind_of(PaymentDigest)])
        )
      end

      context 'already added to payment digests' do
        let(:digests) do
          account.users.map do |u|
            create :payment_digest, user: u, process_date: record.process_date
          end
        end

        before { record.update(payment_digests: digests) }

        it 'does nothing' do
          expect { record.add_to_payment_digest }.to_not(
            change { record.reload.payment_digests.to_a }
          )
        end
      end
    end

    context 'object is not for paysomeone' do
      let(:record) { create(described_class.name.underscore) }

      it 'does nothing' do
        expect { record.add_to_payment_digest }.to_not(
          change { record.reload.payment_digests.to_a }
        )
      end
    end
  end
end
