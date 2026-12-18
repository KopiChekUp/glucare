Feature: Status gula darah
  Sebagai pasien, saya ingin tahu apakah hasil cek gula darah saya
  rendah, normal, atau tinggi supaya bisa segera bertindak.

  Scenario Outline: Status ditentukan dari kadar gula darah
    Given kadar gula darah {<kadar>} mg/dL
    When status gula darah dihitung
    Then statusnya {<status>}

    Examples:
      | kadar | status   |
      | 55    | 'rendah' |
      | 69.9  | 'rendah' |
      | 70    | 'normal' |
      | 110   | 'normal' |
      | 140   | 'normal' |
      | 140.5 | 'tinggi' |
      | 250   | 'tinggi' |
