module PaymentDigestable
  extend ActiveSupport::Concern

  included do
    has_many :payment_digest_objects, as: :payment
    has_many :payment_digests, through: :payment_digest_objects

    def add_to_payment_digest
      return unless paysomeone?
      return if process_date.blank?

      account.users.each do |user|
        digest =
          PaymentDigest.create_or_find_by!(
            user: user,
            process_date: process_date
          )

        if digest.present? && !payment_digests.include?(digest)
          payment_digests << digest
        end
      end
    end

    def paysomeone?
      return false unless self.respond_to?(:context)

      context.in?([PaySomeone::Query::CONTEXT, PaySomeone::Query::BILL_CONTEXT])
    end

    def process_date
      try(:process_on) || try(:send_date)
    end
  end
end
