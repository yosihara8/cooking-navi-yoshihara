<script def>
{
  "navigationBarTitleText": "料理ナビ試作"
}
</script>

<script setup>
const INGREDIENTS = [
  ['じゃがいも', '4個'],
  ['玉ねぎ', '1個'],
  ['にんじん', '1本'],
  ['牛こま切れ肉', '200g'],
  ['しらたき', '1袋'],
  ['だし汁', '300ml'],
  ['しょうゆ', '大さじ3'],
  ['みりん', '大さじ2'],
  ['酒', '大さじ2'],
  ['砂糖', '大さじ1'],
  ['サラダ油', '大さじ1']
];

const STEPS = [
  {
    title: 'ステップ1・食材の下ごしらえ',
    body: 'じゃがいもは一口大に切って水にさらす。玉ねぎはくし形、にんじんは乱切りにする。',
    timer: 0
  },
  {
    title: 'ステップ2・しらたきの下処理',
    body: 'しらたきは下ゆでして、食べやすい長さに切る。',
    timer: 0
  },
  {
    title: 'ステップ3・牛肉と野菜を炒める',
    body: '鍋に油を熱し、牛肉を炒める。色が変わったら野菜を加えて炒め合わせる。',
    timer: 0
  },
  {
    title: 'ステップ4・調味料で15分煮る',
    body: 'だし汁と調味料を全部加え、落としぶたをして中火で15分煮る。',
    timer: 900
  },
  {
    title: 'ステップ5・しらたきを加えて5分煮る',
    body: 'しらたきを加えて、さらに5分煮る。',
    timer: 300
  },
  {
    title: 'ステップ6・完成判定',
    body: 'じゃがいもに竹串がすっと通れば完成。火を止めて少し置くと味がなじむ。',
    timer: 0
  }
];

function formatTime(totalSeconds) {
  const m = Math.floor(totalSeconds / 60);
  const s = totalSeconds % 60;
  return m + ':' + (s < 10 ? '0' : '') + s;
}

export default {
  data: {
    screen: 0,
    heading: '料理ナビ試作',
    lines: INGREDIENTS.map((item) => item[0] + ' ' + item[1]),
    dots: '',
    timerText: '',
    showTimer: false,
    isWelcome: true,
    isLast: false,
    hasPrev: false,
    listening: false
  },

  onLoad() {
    this._timerId = null;
    this._remaining = 0;
    this._rec = null;
    this.speak('料理ナビ試作。材料を確認したら、開始してください。');
    this.startListening();
  },

  speak(text) {
    try {
      speechSynthesis.speak(new SpeechSynthesisUtterance(text), 'immediate');
    } catch (e) {
      console.log('speak failed', e);
    }
  },

  startListening() {
    try {
      if (this._rec) {
        try { this._rec.start(); } catch (e) {}
        return;
      }
      const rec = new SpeechRecognition();
      rec.lang = 'ja-JP';
      rec.continuous = false;
      rec.interimResults = false;
      rec.onresult = (event) => {
        try {
          const transcript = event.results[event.resultIndex][0].transcript || '';
          this.handleVoice(transcript);
        } catch (e) {}
      };
      rec.onend = () => {
        if (this.data.listening) {
          try { rec.start(); } catch (e) {}
        }
      };
      rec.onerror = () => {};
      this._rec = rec;
      this.setData({ listening: true });
      rec.start();
    } catch (e) {
      console.log('recognition unavailable', e);
    }
  },

  handleVoice(text) {
    if (!text) return;
    if (text.indexOf('もう一度') >= 0 || text.indexOf('もういちど') >= 0) {
      this.repeatStep();
    } else if (text.indexOf('戻') >= 0) {
      this.prevStep();
    } else if (text.indexOf('次') >= 0 || text.indexOf('開始') >= 0 || text.indexOf('はじめ') >= 0) {
      this.nextStep();
    }
  },

  stopTimer() {
    if (this._timerId) {
      clearInterval(this._timerId);
      this._timerId = null;
    }
  },

  startTimer(seconds) {
    this.stopTimer();
    this._remaining = seconds;
    this.setData({ timerText: formatTime(this._remaining), showTimer: true });
    this._timerId = setInterval(() => {
      this._remaining -= 1;
      if (this._remaining <= 0) {
        this.stopTimer();
        this.setData({ timerText: '0:00' });
        this.speak('タイマーが終わりました。');
        return;
      }
      this.setData({ timerText: formatTime(this._remaining) });
    }, 1000);
  },

  showStep(index) {
    const step = STEPS[index];
    let dots = '';
    for (let i = 0; i < STEPS.length; i += 1) {
      dots += i <= index ? '●' : '○';
    }
    this.stopTimer();
    this.setData({
      screen: index + 1,
      heading: step.title,
      lines: [step.body],
      dots: dots,
      timerText: '',
      showTimer: step.timer > 0,
      isWelcome: false,
      isLast: index === STEPS.length - 1,
      hasPrev: true
    });
    this.speak(step.title + '。' + step.body);
    if (step.timer > 0) {
      this.startTimer(step.timer);
    }
  },

  nextStep() {
    const current = this.data.screen;
    if (current >= STEPS.length) return;
    this.showStep(current);
    this.startListening();
  },

  prevStep() {
    const current = this.data.screen;
    if (current <= 1) {
      this.stopTimer();
      this.setData({
        screen: 0,
        heading: '料理ナビ試作',
        lines: INGREDIENTS.map((item) => item[0] + ' ' + item[1]),
        dots: '',
        timerText: '',
        showTimer: false,
        isWelcome: true,
        isLast: false,
        hasPrev: false
      });
      this.speak('材料一覧に戻りました。');
      return;
    }
    this.showStep(current - 2);
  },

  repeatStep() {
    const current = this.data.screen;
    if (current === 0) {
      this.speak('料理ナビ試作。材料を確認したら、開始してください。');
      return;
    }
    const step = STEPS[current - 1];
    this.speak(step.title + '。' + step.body);
  },

  onKeyUp(event) {
    if (event.code === 'Enter' || event.code === 'GlobalHook') {
      this.nextStep();
    }
  }
}
</script>

<page>
  <view class="container">
    <text class="dots" ink:if="{{ dots }}">{{ dots }}</text>
    <text class="title">{{ heading }}</text>
    <view class="lines">
      <text class="line" ink:for="{{ lines }}" ink:for-item="line">{{ line }}</text>
    </view>
    <text class="timer" ink:if="{{ showTimer }}">{{ timerText }}</text>
    <view class="buttons">
      <button ink:if="{{ isWelcome }}" bindtap="nextStep">開始する</button>
      <button ink:if="{{ hasPrev }}" bindtap="prevStep">戻る</button>
      <button ink:if="{{ !isWelcome }}" bindtap="repeatStep">もう一度</button>
      <button ink:if="{{ !isLast && !isWelcome }}" bindtap="nextStep">次へ</button>
    </view>
    <text class="hint">音声コマンド：次 / 戻って / もう一度</text>
  </view>
</page>

<style>
.container {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  height: 100vh;
  padding: 10px;
  box-sizing: border-box;
}
.dots {
  color: #40FF5E;
  font-size: 14px;
  line-height: 18px;
  margin-bottom: 6px;
  text-align: center;
}
.title {
  color: #40FF5E;
  font-size: 22px;
  line-height: 26px;
  width: 100%;
  text-align: center;
  margin-bottom: 10px;
}
.lines {
  display: flex;
  flex-direction: column;
  align-items: center;
}
.line {
  color: #40FF5E;
  font-size: 17px;
  line-height: 22px;
  text-align: center;
}
.timer {
  color: #40FF5E;
  font-size: 40px;
  line-height: 44px;
  text-align: center;
  margin-top: 8px;
}
.buttons {
  display: flex;
  flex-direction: row;
  justify-content: center;
  margin-top: 12px;
}
button {
  color: #40FF5E;
  border: 1px solid #40ff5d42;
  border-radius: 12px;
  box-sizing: border-box;
  padding: 5px;
  width: 84px;
  line-height: 22px;
  text-align: center;
  margin-left: 4px;
  margin-right: 4px;
}
.hint {
  color: #40FF5E;
  font-size: 12px;
  line-height: 16px;
  text-align: center;
  margin-top: 10px;
}
</style>
