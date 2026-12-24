// Copyright (C) 2024 kaxori.
// Use of this source code is governed by an MIT-style license
// that can be found in the LICENSE file.

/**
RTTTL player.

Converts music string in "Ring Tone Text Transfer Language" code into pitch and duration.
*/

/*
Inspired by the idea of ​​reusing the piezo detectors contained in discarded smoke detectors, 
the desire to play melodies arose. 

Wiki RTTTL:
=> https://de.wikipedia.org/wiki/Ring_Tones_Text_Transfer_Language

RTTTL Format Specifications:
=> http://merwin.bespin.org/t4a/specs/nokia_rtttl.txt

To play RTTTL online:
=> https://adamonsoon.github.io/rtttl-play/

Collection of 
=> https://1j01.github.io/rtttl.js/

*/

import .pitch


/**
Datatype to hold a tone consisting of pitch and duration.
*/
class Tone_:
  pitch /int?       // frequency in Hz
  duration /int?    // duration in ms
  constructor .pitch .duration:


/**
The rtttl-player converts the RTTTL melody string into a Tone list. 
*/
class rtttl-player:

  static TITLE-SECTION ::= 0
  static DEFAULTS-SECTION ::= 1
  static NOTES-SECTION ::= 2
  section_ /List/*<string>*/ := []

  default_ := {:}                     // extracted default values
  tones_ /List/*<Tone_>*/             // extracted tones
  player_ /Lambda                     // external play function


  constructor .player_: 
    tones_ = []


  /**
  Converts the RTTTL melody string into a Tone list and play each tone.
  @param melody The melody string specified in RTTTL.
  */
  play melody/string:
    tones_.clear
    parse-sections_ melody
    parse-defaults_ 
    parse-tones_ section_[NOTES-SECTION]
    play-tones_


  /**
  Splits the melody string into the 3 sections title, defaults, notes.
  */
  parse-sections_ melody:
    section_ = (melody.split ":")
    if section_.size != 3:
      throw "RTTTL error: 3 sections expected"

  /**
  Extracts from default section the values of note length, octave and beats per minute.
  */
  parse-defaults_:
    section := (section_[DEFAULTS-SECTION].split ",")
    if section.size != 3:
      throw "RTTTL error: 3 default specifications expected"

    section.do: | entry/string |
      parts := entry.split "="
      if parts.size != 2: throw "RTTTL error: '$entry' is not a default specification"
      label := parts[0].trim
      value := int.parse parts[1].trim
      if label == "d":
        default_["fraction"] = value
      else if label == "o":
        default_["octave"] = value
      else if label == "b":
        default_["whole-note-ms"] = 4*60*1000/value
      else:
        throw "RTTTL error: '$entry' contains unknown data"


  /**
  Converts the specified music tones into pitch/duration values.
  */
  parse-tones_ tones/string:
    tone := tones.split ","
    if tone.size <= 1:
      throw "error RTTTL: tones expected"

    tone.do: tones_.add (parse-tone_ it.trim)


  /**
  Converts a single tone, like "8c#6.", into its pitch and duration.
  It consists of the note length, the note, the octave and a dot. All but the note are optional.
  The dot is accepted in front of the octave, too, as many melodies have it there.
  */
  parse-tone_ tone/string -> Tone_:
    position := 0

    // Returns the number at the current position, or null if there is none.
    parse-number := :
      start := position
      while position < tone.size and '0' <= tone[position] <= '9': position++
      start == position ? null : int.parse tone[start..position]

    parse-dot := :
      is-dot := position < tone.size and tone[position] == '.'
      if is-dot: position++
      is-dot

    fraction := parse-number.call or default_["fraction"]

    start := position
    if position < tone.size: position++
    if position < tone.size and tone[position] == '#': position++
    note := tone[start..position]

    is-dotted := parse-dot.call
    octave := parse-number.call or default_["octave"]
    if parse-dot.call: is-dotted = true
    if position != tone.size: throw "error: note $tone unknown"

    duration := default_["whole-note-ms"] / fraction
    if is-dotted: duration += duration/2

    if note == "p": return Tone_ 0 duration
    if note == "h": note = "b"
    pitch := PITCH.get "$note$octave" --if-absent=: throw "error: note $tone unknown"
    return Tone_ pitch duration


  /**
  Play all tones in list using an external lambda function.
  */
  play-tones_:
    tones_.do:
      //print "pitch: $(%5d it.pitch), duration: $it.pitch ms"
      player_.call it.pitch it.duration

//EOF.