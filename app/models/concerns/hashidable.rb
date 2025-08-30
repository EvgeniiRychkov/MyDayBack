module Hashidable
  extend ActiveSupport::Concern

  included do
    def self.hashid_salt
      Rails.application.credentials.secret_key_base[0..15]
    end

    def self.hashid_min_length
      8
    end

    def self.hashid_alphabet
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890'
    end

    def self.hashid
      @hashid ||= Hashids.new(hashid_salt, hashid_min_length, hashid_alphabet)
    end

    def hashid
      self.class.hashid.encode(id)
    end

    def self.find_by_hashid(hashid)
      id = self.hashid.decode(hashid).first
      find(id) if id
    end

    def self.find(hashid_or_id)
      if hashid_or_id.is_a?(String) && hashid_or_id.length > 10
        find_by_hashid(hashid_or_id)
      else
        super(hashid_or_id)
      end
    end
  end
end
