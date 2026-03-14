import { StatusBar } from 'expo-status-bar';
import {
  Image,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  View,
} from 'react-native';
import { useCallback, useState } from 'react';
import {
  ExpoSpeechRecognitionModule,
  useSpeechRecognitionEvent,
} from 'expo-speech-recognition';
import { colors, radius, spacing } from './constants/theme';
import { CATEGORIES } from './constants/categories';
import { useFinnChat } from './lib/useFinnChat';
import { computeUserStats } from './lib/stats';
import type { Entry } from './lib/types';

const FinnAvatar = require('./assets/finn-avatar.png');

export default function App() {
  const [inputText, setInputText] = useState('');
  const [isListening, setIsListening] = useState(false);
  const [voiceError, setVoiceError] = useState<string | null>(null);
  const [entries, setEntries] = useState<Entry[]>([]);

  const getUserStats = useCallback(async () => {
    return computeUserStats(entries);
  }, [entries]);

  const { conversationHistory, sendMessage, isLoading, error } = useFinnChat({
    getUserStats,
  });

  useSpeechRecognitionEvent('result', (event) => {
    const t = event.results?.[0]?.transcript;
    if (t) setInputText((prev) => (prev ? `${prev} ${t}` : t));
  });
  useSpeechRecognitionEvent('end', () => setIsListening(false));
  useSpeechRecognitionEvent('error', () => {
    setIsListening(false);
    setVoiceError('未识别到语音');
  });

  const startVoice = useCallback(async () => {
    setVoiceError(null);
    try {
      const result = await ExpoSpeechRecognitionModule.requestPermissionsAsync();
      if (!result.granted) {
        setVoiceError('需要麦克风与语音识别权限');
        return;
      }
      if (!ExpoSpeechRecognitionModule.isRecognitionAvailable()) {
        setVoiceError('当前设备不支持语音识别');
        return;
      }
      ExpoSpeechRecognitionModule.start({ lang: 'zh-CN' });
      setIsListening(true);
    } catch {
      setVoiceError('语音识别不可用');
    }
  }, []);

  const stopVoice = useCallback(() => {
    try {
      ExpoSpeechRecognitionModule.stop();
    } catch {}
    setIsListening(false);
  }, []);

  const handleSend = useCallback(async () => {
    if (!inputText.trim() || isLoading) return;
    const text = inputText.trim();
    setInputText('');
    const result = await sendMessage(text);
    if (result?.intent === 'record' && result.amount != null) {
      setEntries((prev) => [
        ...prev,
        {
          id: `entry-${Date.now()}-${Math.random().toString(36).slice(2, 9)}`,
          userText: text,
          amount: result.amount,
          currency: result.currency ?? 'CNY',
          category: result.category ?? '其他',
          emotion: result.emotion ?? '还好',
          feedback: result.feedback ?? '记下来了。',
          mood: result.mood ?? 'normal',
          insight: result.insight ?? null,
          createdAt: new Date().toISOString(),
        },
      ]);
    }
  }, [inputText, isLoading, sendMessage]);

  return (
    <View style={styles.container}>
      <StatusBar style="light" />
      <KeyboardAvoidingView
        style={styles.keyboard}
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        keyboardVerticalOffset={Platform.OS === 'ios' ? 0 : 0}
      >
        <ScrollView
          style={styles.scroll}
          contentContainerStyle={styles.scrollContent}
          keyboardShouldPersistTaps="handled"
          showsVerticalScrollIndicator={false}
        >
          {/* 无左上角 logo，仅保留大 Finn 形象 */}
          <Image source={FinnAvatar} style={styles.finnAvatar} resizeMode="contain" />
          <Text style={styles.title}>Finn</Text>
          <Text style={styles.subtitle}>精明的狐狸，帮你算账</Text>

          {/* 分类：橙色圆点 + 文字，无杂项 icon */}
          <View style={styles.categoriesWrap}>
            <Text style={styles.categoriesLabel}>分类</Text>
            <View style={styles.categoriesGrid}>
              {CATEGORIES.map((label) => (
                <View key={label} style={styles.categoryPill}>
                  <View style={styles.categoryIcon} />
                  <Text style={styles.categoryText}>{label}</Text>
                </View>
              ))}
            </View>
          </View>

          {voiceError ? (
            <Text style={styles.voiceError}>{voiceError}</Text>
          ) : null}
          {error ? (
            <Text style={styles.voiceError}>{error}</Text>
          ) : null}
          {conversationHistory.length > 0 ? (
            <View style={styles.lastReplyWrap}>
              <Text style={styles.lastReplyLabel}>Finn</Text>
              <Text style={styles.lastReplyText}>
                {conversationHistory.filter((m) => m.role === 'assistant').pop()?.content ?? ''}
              </Text>
            </View>
          ) : null}
        </ScrollView>

        {/* 底部：文字输入 + 发送 + 语音 */}
        <View style={styles.inputRow}>
          <TextInput
            style={styles.input}
            placeholder="花了什么？直接说…"
            placeholderTextColor={colors.textMuted}
            value={inputText}
            onChangeText={setInputText}
            multiline
            maxLength={500}
            editable={!isLoading}
            onSubmitEditing={handleSend}
          />
          <Pressable
            onPress={handleSend}
            disabled={!inputText.trim() || isLoading}
            style={({ pressed }) => [
              styles.sendBtn,
              (!inputText.trim() || isLoading) && styles.sendBtnDisabled,
              pressed && styles.sendBtnPressed,
            ]}
          >
            <Text style={styles.sendBtnText}>{isLoading ? '…' : '发送'}</Text>
          </Pressable>
          <Pressable
            onPressIn={startVoice}
            onPressOut={stopVoice}
            style={({ pressed }) => [
              styles.voiceBtn,
              isListening && styles.voiceBtnActive,
              pressed && styles.voiceBtnPressed,
            ]}
          >
            <View style={styles.voiceBtnIcon} />
          </Pressable>
        </View>
      </KeyboardAvoidingView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.bg,
  },
  keyboard: {
    flex: 1,
  },
  scroll: {
    flex: 1,
  },
  scrollContent: {
    paddingHorizontal: spacing.md,
    paddingTop: spacing.lg,
    paddingBottom: spacing.xl,
  },
  finnAvatar: {
    width: 300,
    height: 300,
    alignSelf: 'center',
    marginBottom: spacing.sm,
  },
  title: {
    color: colors.textPrimary,
    fontSize: 20,
    fontWeight: '600',
    textAlign: 'center',
    marginBottom: 4,
  },
  subtitle: {
    color: colors.textSecondary,
    fontSize: 15,
    textAlign: 'center',
    marginBottom: spacing.lg,
  },
  categoriesWrap: {
    marginTop: spacing.md,
  },
  categoriesLabel: {
    color: colors.textSecondary,
    fontSize: 12,
    marginBottom: spacing.sm,
  },
  categoriesGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: spacing.sm,
  },
  categoryPill: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.pill,
    paddingVertical: spacing.xs,
    paddingLeft: spacing.xs,
    paddingRight: spacing.sm,
  },
  categoryIcon: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: colors.primary,
    marginRight: spacing.xs,
  },
  categoryText: {
    color: colors.textPrimary,
    fontSize: 12,
  },
  voiceError: {
    color: colors.textMuted,
    fontSize: 12,
    marginTop: spacing.sm,
  },
  lastReplyWrap: {
    marginTop: spacing.md,
    paddingVertical: spacing.sm,
    paddingHorizontal: spacing.sm,
    backgroundColor: colors.surface,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
  },
  lastReplyLabel: {
    color: colors.textSecondary,
    fontSize: 11,
    marginBottom: 4,
  },
  lastReplyText: {
    color: colors.textPrimary,
    fontSize: 14,
  },
  inputRow: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
    paddingBottom: spacing.lg,
    backgroundColor: colors.bg,
    borderTopWidth: 1,
    borderTopColor: colors.border,
  },
  input: {
    flex: 1,
    minHeight: 44,
    maxHeight: 100,
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.primaryBorder,
    borderRadius: radius.button,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
    color: colors.textPrimary,
    fontSize: 15,
    marginRight: spacing.sm,
  },
  sendBtn: {
    alignSelf: 'flex-end',
    justifyContent: 'center',
    paddingHorizontal: spacing.sm,
    minHeight: 44,
    marginRight: spacing.sm,
  },
  sendBtnDisabled: {
    opacity: 0.5,
  },
  sendBtnPressed: {
    opacity: 0.7,
  },
  sendBtnText: {
    color: colors.primary,
    fontSize: 15,
    fontWeight: '600',
  },
  voiceBtn: {
    width: 44,
    height: 44,
    borderRadius: radius.button,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
  },
  voiceBtnActive: {
    opacity: 0.85,
  },
  voiceBtnPressed: {
    opacity: 0.7,
  },
  voiceBtnIcon: {
    width: 18,
    height: 18,
    borderRadius: 9,
    backgroundColor: colors.bg,
  },
});
