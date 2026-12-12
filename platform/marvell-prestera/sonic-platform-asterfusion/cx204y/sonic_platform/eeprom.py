from sonic_eeprom.eeprom_tlvinfo import EepromDefaultVisitor, TlvInfoDecoder


class _Fields(EepromDefaultVisitor):
    def __init__(self):
        self.values = {}

    def visit_tlv(self, name, code, length, value):
        if code == TlvInfoDecoder._TLV_CODE_VENDOR_EXT and length >= 4:
            # Preserve the vendor's enterprise-number + payload display.
            raw = bytearray.fromhex(value.replace('0x', ''))
            value = str(int.from_bytes(raw[:4], 'big')) + str(raw[4:])
        self.values[f'0x{code:02X}'] = value


class Eeprom(TlvInfoDecoder):
    def __init__(self):
        super().__init__('/sys/bus/i2c/devices/7-0050/eeprom', 0, '', True)
        self._data = self.read_eeprom()
        fields = _Fields()
        self.visit_eeprom(self._data, fields)
        self._info = fields.values

    def _text(self, code, data):
        valid, field = self.get_tlv_field(self._data if data is None else data, code)
        return field[2].decode('ascii') if valid else 'N/A'

    def modelstr(self, data=None):
        return self._text(self._TLV_CODE_PRODUCT_NAME, data)

    def serial_number_str(self, data=None):
        return self._text(self._TLV_CODE_SERIAL_NUMBER, data)

    def part_number_str(self, data=None):
        return self._text(self._TLV_CODE_PART_NUMBER, data)

    def base_mac_addr(self, data=None):
        valid, field = self.get_tlv_field(self._data if data is None else data, self._TLV_CODE_MAC_BASE)
        return field[2].hex(':').upper() if valid and field[1] == 6 else 'N/A'

    base_mac_address = base_mac_addr

    def system_eeprom_info(self):
        return self._info
